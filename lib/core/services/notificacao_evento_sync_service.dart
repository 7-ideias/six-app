import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import 'auth_service.dart';
import 'http_client_factory.dart';
import 'notificacao_service.dart';

class NotificacaoEventoSyncService {
  NotificacaoEventoSyncService({
    AuthService? authService,
    http.Client? httpClient,
    NotificacaoService? notificacaoService,
  }) : _authService = authService ?? AuthService(),
       _httpClient = httpClient ?? createHttpClient(),
       _notificacaoService = notificacaoService ?? NotificacaoService();

  static const Duration _janelaInicial = Duration(hours: 24);
  static const int _limite = 100;
  static const String _cursorPrefix = 'six.notificacoes.cursor.v2';
  static final _pending = <NotificationInbox, Future<int>>{};

  final AuthService _authService;
  final http.Client _httpClient;
  final NotificacaoService _notificacaoService;

  static final _avisosPendentes = <NotificationInbox, Future<void>>{};

  Future<void> sincronizarAvisosPermissoes() {
    final inbox = _notificacaoService.inbox;
    if (inbox == null || inbox.company.isEmpty) return Future.value();
    return _avisosPendentes.putIfAbsent(inbox, () => _buscarAvisos(inbox)
        .whenComplete(() { _avisosPendentes.remove(inbox); }));
  }

  Future<void> _buscarAvisos(NotificationInbox inbox) async {
    try {
      final token = await _authService.getAccessToken();
      if (token == null || !identical(inbox, _notificacaoService.inbox)) return;
      final resposta = await _httpClient.get(
        Uri.parse('${AppConfig.baseUrl}/private/api/notificacoes/permissoes'),
        headers: {'Authorization': 'Bearer $token', 'idUnicoDaEmpresa': inbox.company},
      );
      if (resposta.statusCode != 200) return;
      final eventos = jsonDecode(utf8.decode(resposta.bodyBytes)) as List;
      final prefs = await SharedPreferences.getInstance();
      final chave = '${inbox.storageKey}.ultimoAvisoPermissoes';
      final ultimo = prefs.getString(chave);
      final novos = eventos.takeWhile((e) => e['eventId'] != ultimo).toList();
      for (final evento in novos.reversed) {
        if (!identical(inbox, _notificacaoService.inbox)) return;
        final payload = Map<String, dynamic>.from(evento['payload'] as Map);
        if (!inbox.acceptsPush(payload) || !ehAvisoPermissoes(payload)) continue;
        await _notificacaoService.registrarPayloadPersistente({...payload, 'canal': 'SYNC_BACKEND'});
        await prefs.setString(chave, evento['eventId'] as String);
      }
    } catch (error) {
      debugPrint('Falha ao sincronizar avisos de permissões: $error');
    }
  }

  Future<int> syncForLoggedUser() async {
    final inbox = _notificacaoService.inbox;
    if (inbox == null || inbox.company.isEmpty) return 0;
    return _pending.putIfAbsent(inbox, () => _syncInternal(inbox)
        .whenComplete(() { _pending.remove(inbox); }));
  }

  Future<int> _syncInternal(NotificationInbox inbox) async {
    final String accessToken =
        (await _authService.getAccessToken())?.trim() ?? '';
    final String idUnicoDaEmpresa = inbox.company;
    if (accessToken.isEmpty || !identical(_notificacaoService.inbox, inbox)) {
      return 0;
    }

    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final String cursorKey = '$_cursorPrefix.${inbox.storageKey}';
    final DateTime inicioDaRequisicao = DateTime.now().toUtc();
    final DateTime desde =
        DateTime.tryParse(preferences.getString(cursorKey) ?? '')?.toUtc() ??
        inicioDaRequisicao.subtract(_janelaInicial);
    final Uri uri =
        Uri.parse(
          '${AppConfig.baseUrl}/private/api/notificacoes/eventos',
        ).replace(
          queryParameters: <String, String>{
            'desde': desde.toIso8601String(),
            'limite': _limite.toString(),
          },
        );

    try {
      final http.Response response = await _httpClient.get(
        uri,
        headers: <String, String>{
          'accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
          'idUnicoDaEmpresa': idUnicoDaEmpresa,
        },
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint(
          '[NotificacaoEventoSyncService] Backend recusou sincronizacao: '
          '${response.statusCode} ${response.body}',
        );
        return 0;
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! List) {
        debugPrint(
          '[NotificacaoEventoSyncService] Resposta de eventos invalida.',
        );
        return 0;
      }

      DateTime ultimoEvento = desde;
      int registrados = 0;
      int eventosValidos = 0;
      for (final dynamic item in decoded) {
        if (!identical(_notificacaoService.inbox, inbox)) return registrados;
        if (item is! Map) {
          continue;
        }

        final Map<String, dynamic> envelope = Map<String, dynamic>.from(item);
        final dynamic rawPayload = envelope['payload'];
        if (rawPayload is! Map) {
          continue;
        }
        eventosValidos++;

        final Map<String, dynamic> payload = <String, dynamic>{
          ...Map<String, dynamic>.from(rawPayload),
          if (envelope['eventId'] != null) 'eventId': envelope['eventId'],
          if (envelope['recebidoEmIso'] != null)
            'recebidoEmIso': envelope['recebidoEmIso'],
          'canal': 'SYNC_BACKEND',
        };
        if (await _notificacaoService.registrarPayloadPersistente(payload)) {
          registrados++;
        }

        final DateTime? recebidoEm = DateTime.tryParse(
          envelope['recebidoEmIso']?.toString() ?? '',
        )?.toUtc();
        if (recebidoEm != null && recebidoEm.isAfter(ultimoEvento)) {
          ultimoEvento = recebidoEm;
        }
      }

      final DateTime cursorSeguro = eventosValidos >= _limite
          ? ultimoEvento
          : inicioDaRequisicao;
      if (!identical(_notificacaoService.inbox, inbox)) return registrados;
      await preferences.setString(cursorKey, cursorSeguro.toIso8601String());
      return registrados;
    } catch (error) {
      debugPrint(
        '[NotificacaoEventoSyncService] Falha temporaria ao sincronizar: '
        '$error',
      );
      return 0;
    }
  }
}
