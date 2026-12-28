import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../config/app_config.dart';
import 'auth_service.dart';
import 'http_client_factory.dart';
import 'connection_monitor.dart';
import 'websocket_service.dart';
import 'notificacao_service.dart';

class SessaoRecebimento {
  SessaoRecebimento({this.validade = const Duration(seconds: 12)});
  final Duration validade;
  final _consultas = <String, Future<String?>>{};
  final _cache = <String, ({DateTime hora, String id})>{};
  void invalidar() {
    _cache.clear();
    _consultas.clear();
  }

  Future<String?> buscar(
    String escopo,
    Future<String?> Function() carregar, {
    bool confirmar = false,
  }) {
    final dado = _cache[escopo];
    if (!confirmar &&
        dado != null &&
        DateTime.now().difference(dado.hora) < validade)
      return Future.value(dado.id);
    final anterior = _consultas[escopo];
    if (anterior != null) return anterior;
    _cache.remove(escopo);
    late final Future<String?> consulta;
    consulta = Future.sync(carregar)
        .then((id) {
          if (_consultas[escopo] != consulta)
            throw const FalhaFinanceira('MUDOU');
          if (id == null || id.trim().isEmpty) return null;
          _cache[escopo] = (hora: DateTime.now(), id: id);
          return id;
        })
        .whenComplete(() {
          if (_consultas[escopo] == consulta) _consultas.remove(escopo);
        });
    return _consultas[escopo] = consulta;
  }
}

class FalhaFinanceira implements Exception {
  const FalhaFinanceira(this.codigo, [this.protocolo]);
  final String codigo;
  final String? protocolo;
}

class ControleRecebimento {
  static final sessoes = SessaoRecebimento();
  static final mudancas = ValueNotifier<int>(0);
  static bool _iniciado = false;
  static void iniciar() {
    if (_iniciado) return;
    _iniciado = true;
    ConnectionMonitor.instance.recovered.addListener(invalidar);
    mudancas.addListener(() => unawaited(recuperar()));
    stompMessages
        .where(
          (m) =>
              (m['tipoDeEvento'] ?? '').toString().contains('DASHBOARD') ||
              (m['tipoDeEvento'] ?? '').toString().contains('CAIXA'),
        )
        .listen((_) => invalidar());
  }

  static void invalidar() {
    sessoes.invalidar();
    mudancas.value++;
  }

  static String chave(String empresa, String usuario, String referencia) =>
      'six.receive.${jsonEncode([empresa, usuario, referencia])}';
  static const _endpoint = '/private/api/caixa/controle-recebimentos';
  static Future<List<Map<String, dynamic>>> consultar(
    String empresa,
    String usuario, {
    String? protocolo,
    String? acao,
    Map<String, String>? revisao,
  }) async {
    final auth = AuthService();
    final token = await auth.getAccessToken();
    if (await auth.getEmpresaId() != empresa ||
        await auth.getUserId() != usuario)
      throw const FalhaFinanceira('MUDOU');
    final client = createHttpClient();
    try {
      final base = Uri.parse('${AppConfig.baseUrl}$_endpoint');
      final url =
          acao != null
              ? Uri.parse('$base/$protocolo/$acao')
              : base.replace(
                queryParameters:
                    protocolo == null ? null : {'chave': protocolo},
              );
      final headers = {
        'Authorization': 'Bearer $token',
        'idUnicoDaEmpresa': empresa,
      };
      final r = await (acao == null
              ? client.get(url, headers: headers)
              : client.post(
                url,
                headers: {
                  ...headers,
                  if (revisao != null)
                    'Content-Type': 'application/json; charset=utf-8',
                },
                body: revisao == null ? null : jsonEncode(revisao),
              ))
          .timeout(const Duration(seconds: 10));
      if (r.statusCode == 404 && protocolo != null) return [];
      if (r.statusCode != 200) throw const FalhaFinanceira('CONSULTA');
      final body = jsonDecode(utf8.decode(r.bodyBytes));
      return body is List
          ? body.cast<Map<String, dynamic>>()
          : [body as Map<String, dynamic>];
    } finally {
      client.close();
    }
  }

  static final _ativas = <String>{};
  static Future<T> executar<T>({
    required String referencia,
    required String sessao,
    required double saldo,
    required Future<T> Function() enviar,
  }) async {
    final auth = AuthService();
    final empresa = await auth.getEmpresaId(), usuario = await auth.getUserId();
    if (empresa == null || usuario == null)
      throw const FalhaFinanceira('MUDOU');
    final key = chave(empresa, usuario, referencia);
    if (!_ativas.add(key)) throw const FalhaFinanceira('VERIFICANDO');
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final anterior = prefs.getString(key);
      if (anterior != null) {
        final estado = await consultar(empresa, usuario, protocolo: anterior);
        if (estado.isEmpty || estado.first['situacao'] == 'VERIFICANDO')
          throw FalhaFinanceira('VERIFICANDO', anterior);
        await prefs.remove(key);
        throw FalhaFinanceira(
          estado.first['situacao'] == 'CONFIRMADO' ? 'CONFIRMADO' : 'REJEITADO',
          anterior,
        );
      }
      final id = const Uuid().v4();
      if (!await prefs.setString(key, id))
        throw const FalhaFinanceira('CONSULTA');
      try {
        final result = await runZoned(
          enviar,
          zoneValues: {
            _zona: (
              empresa: empresa,
              usuario: usuario,
              id: id,
              sessao: sessao,
              saldo: saldo,
            ),
          },
        );
        await prefs.remove(key);
        invalidar();
        return result;
      } on FalhaFinanceira catch (e) {
        if (e.codigo != 'VERIFICANDO') {
          await prefs.remove(key);
        } else {
          invalidar();
          _agendar();
        }
        rethrow;
      } catch (_) {
        invalidar();
        _agendar();
        throw FalhaFinanceira('VERIFICANDO', id);
      }
    } finally {
      _ativas.remove(key);
    }
  }

  static String mensagemFalha(Object erro, String Function(String) traduzir) {
    final falha = erro is FalhaFinanceira ? erro : null;
    final chave = switch (falha?.codigo) {
      'CAIXA_FECHADO' => 'openInfo',
      'SALDO_ALTERADO' => 'balance',
      'VERIFICANDO' => 'uncertain',
      'CONFIRMADO' => 'paid',
      'REJEITADO' => 'refused',
      _ => 'error',
    };
    final texto = traduzir('receiptFlow.$chave');
    return falha?.protocolo == null ? texto : '$texto · SX-${falha!.protocolo}';
  }

  static Timer? _timer;
  static final _recuperando = <String>{};
  static void _agendar() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 8), () => unawaited(recuperar()));
  }

  static Future<void> recuperar() async {
    final avisos = NotificacaoService();
    final inbox = avisos.inbox;
    if (inbox == null ||
        inbox.company.isEmpty ||
        !_recuperando.add(inbox.storageKey))
      return;
    bool pendente = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      for (final key in prefs.getKeys().where(
        (k) => k.startsWith('six.receive.'),
      )) {
        if (_ativas.contains(key)) continue;
        final info = jsonDecode(key.substring('six.receive.'.length));
        if (info[0] != inbox.company || info[1] != inbox.user) continue;
        final id = prefs.getString(key);
        if (id == null) continue;
        var resultado = await consultar(
          inbox.company,
          inbox.user,
          protocolo: id,
        );
        if (resultado.isEmpty) {
          // Nunca repetir o débito. Reservar a chave como rejeitada se o servidor ainda não a recebeu.
          resultado = await consultar(
            inbox.company,
            inbox.user,
            protocolo: id,
            acao: 'verificar',
          );
        }
        if (!identical(inbox, avisos.inbox)) return;
        final estado = resultado.firstOrNull?['situacao'];
        if (estado != 'CONFIRMADO' && estado != 'REJEITADO') {
          pendente = true;
          continue;
        }
        if (prefs.getString(key) == id) await prefs.remove(key);
        if (!identical(inbox, avisos.inbox)) return;
        await avisos.registrarPayloadPersistente({
          'tipoDeEvento': 'RECEBIMENTO_$estado',
          'eventId': '$id:$estado',
          'protocolo': 'SX-$id',
          'notificationRecipient': inbox.user,
          'notificationCompany': inbox.company,
        });
        invalidar();
      }
    } catch (_) {
      pendente = true;
    } finally {
      _recuperando.remove(inbox.storageKey);
      if (pendente) _agendar();
    }
  }

  static final _zona = Object();
  static Future<http.Response> enviar(
    http.Client client,
    Uri url, {
    required Map<String, String> headers,
    required String body,
  }) async {
    final op =
        Zone.current[_zona]
            as ({
              String empresa,
              String usuario,
              String id,
              String sessao,
              double saldo,
            })?;
    if (op == null) return client.post(url, headers: headers, body: body);
    if (headers['idUnicoDaEmpresa'] != op.empresa ||
        await AuthService().getUserId() != op.usuario)
      throw const FalhaFinanceira('MUDOU');
    final r = await client
        .post(
          url.replace(
            queryParameters: {
              ...url.queryParameters,
              'operacaoSix': op.id,
              'sessaoSix': op.sessao,
              'saldoEsperadoSix': op.saldo.toStringAsFixed(2),
            },
          ),
          headers: headers,
          body: body,
        )
        .timeout(const Duration(seconds: 30));
    if (r.statusCode >= 400) {
      String? code;
      try {
        code = jsonDecode(r.body)['code']?.toString();
      } catch (_) {}
      if (r.statusCode >= 500 ||
          code == 'OPERACAO_EXISTENTE' ||
          r.statusCode == 408)
        throw FalhaFinanceira('VERIFICANDO', op.id);
      throw FalhaFinanceira(code ?? 'RECUSADO', op.id);
    }
    return r;
  }
}
