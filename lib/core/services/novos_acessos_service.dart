import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'auth_service.dart';
import 'http_client_factory.dart';
import 'notificacao_service.dart';

class NovosAcessosService extends ChangeNotifier {
  NovosAcessosService({http.Client? client, AuthService? auth})
    : _client = client ?? createHttpClient(),
      _auth = auth ?? AuthService();

  static final instance = NovosAcessosService().._observarSessao();

  void _observarSessao() {
    void mudou() {
      if (!identical(_scope, NotificacaoService().inbox))
        unawaited(atualizar());
    }

    NotificacaoService().addListener(mudou);
    mudou();
  }

  final http.Client _client;
  final AuthService _auth;
  NotificationInbox? _scope;
  Map<String, String> _pendentes = {};
  final _enviando = <String>{};
  int _revision = 0;

  String? evento(String codigo) =>
      identical(_scope, NotificacaoService().inbox) ? _pendentes[codigo] : null;

  Future<Map<String, String>?> _headers(NotificationInbox inbox) async {
    final token = await _auth.getAccessToken();
    if (!identical(inbox, NotificacaoService().inbox) || token == null)
      return null;
    return {
      'Authorization': 'Bearer $token',
      'idUnicoDaEmpresa': inbox.company,
    };
  }

  Uri _uri(String path) => Uri.parse(
    '${AppConfig.baseUrl}/private/api/notificacoes/permissoes/$path',
  );

  Future<void> atualizar() async {
    final inbox = NotificacaoService().inbox;
    if (!identical(inbox, _scope)) {
      _scope = inbox;
      _pendentes = {};
      notifyListeners();
    }
    final revision = ++_revision;
    if (inbox == null || inbox.company.isEmpty) return;
    try {
      final headers = await _headers(inbox);
      if (headers == null) return;
      final resposta = await _client.get(_uri('novas'), headers: headers);
      if (resposta.statusCode != 200 ||
          revision != _revision ||
          !identical(inbox, NotificacaoService().inbox))
        return;
      final valores = Map<String, String>.from(
        jsonDecode(utf8.decode(resposta.bodyBytes)) as Map,
      );
      if (!mapEquals(valores, _pendentes)) {
        _pendentes = valores;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Falha ao sincronizar novos acessos: $e');
    }
  }

  void _remover(String codigo, String eventoId) {
    if (evento(codigo) == eventoId) {
      _pendentes.remove(codigo);
      notifyListeners();
    }
  }

  Future<void> descobrir(String codigo, String eventoId) async {
    final inbox = _scope;
    final chave = '$eventoId/$codigo';
    if (inbox == null || evento(codigo) != eventoId || !_enviando.add(chave))
      return;
    try {
      final headers = await _headers(inbox);
      if (headers == null) return;
      final resposta = await _client.post(
        _uri(
          'descoberta',
        ).replace(queryParameters: {'codigo': codigo, 'evento': eventoId}),
        headers: headers,
      );
      if (resposta.statusCode == 204 && identical(inbox, _scope)) {
        _remover(codigo, eventoId);
        await atualizar();
      }
    } catch (e) {
      debugPrint('Falha ao registrar descoberta de acesso: $e');
    } finally {
      _enviando.remove(chave);
    }
  }
}
