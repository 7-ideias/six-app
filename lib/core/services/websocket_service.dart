import 'support_audio_stub.dart' if (dart.library.js_interop) 'support_audio_web.dart';
import 'visibilidade_chat_suporte.dart';
import 'controle_recebimento.dart';
import 'customer_review_service.dart';
import 'customer_invite.dart';
import 'connection_art.dart';
import 'connection_monitor.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:stomp_dart_client/stomp.dart';
import 'package:stomp_dart_client/stomp_config.dart';
import 'package:stomp_dart_client/stomp_frame.dart';

import '../config/app_config.dart';
import 'novos_acessos_service.dart';
import 'auth_service.dart';
import 'billing_http_client.dart';
import 'notificacao_evento_sync_service.dart';
import 'notificacao_service.dart';

final _datasVenda = StreamController<String>.broadcast();
Stream<String> get mudancasDataVenda => _datasVenda.stream;
final _regionalChanges = StreamController<String>.broadcast();
Stream<String> get regionalChanges => _regionalChanges.stream;

StompClient? _stompClient;
bool _stompInicializado = false;
bool _stompDevePermanecerAtivo = false;
int _stompGeneration = 0;
String? _idUnicoDaEmpresaInscrita;
NotificationInbox? _inboxInscrita;
final StreamController<Map<String, dynamic>> _stompMessageController =
    StreamController<Map<String, dynamic>>.broadcast(sync: true);

Function(Map<String, dynamic>)? onMensagemRecebida;
VoidCallback? onStompConectado;
VoidCallback? onStompDesconectado;
ValueChanged<Object>? onStompErro;

Stream<Map<String, dynamic>> get stompMessages =>
    _stompMessageController.stream;

Future<void> connectStomp({String? idUnicoDaEmpresa}) async {
  final inbox = NotificacaoService().inbox;
  final AuthService authService = AuthService();
  final String? empresaId = _normalizarEmpresaId(
    idUnicoDaEmpresa ?? await authService.getEmpresaId(),
  );
  final String accessToken = (await authService.getAccessToken())?.trim() ?? '';
  final bool ehSuper = await authService.hasRealmRole('SUPER_USER');

  if ((empresaId == null && !ehSuper) || accessToken.isEmpty) {
    const String erro =
        'Sessao autenticada incompleta para assinar o WebSocket.';
    debugPrint(erro);
    onStompErro?.call(erro);
    onStompDesconectado?.call();
    return;
  }

  if (_stompDevePermanecerAtivo &&
      identical(inbox, _inboxInscrita) &&
      _idUnicoDaEmpresaInscrita == empresaId &&
      _stompClient != null) {
    return;
  }

  _desativarClienteAtual(notificar: false);

  final int generation = ++_stompGeneration;
  _stompInicializado = true;
  _stompDevePermanecerAtivo = true;
  _idUnicoDaEmpresaInscrita = empresaId;
  _inboxInscrita = inbox;
  ConnectionArt.instance.bind(empresaId);

  var connected = false;
  final Completer<void> conexaoConcluida = Completer<void>();
  final Map<String, String> stompHeaders = <String, String>{
    'Authorization': 'Bearer $accessToken',
    if (empresaId != null) 'idUnicoDaEmpresa': empresaId,
  };
  late final StompClient client;
  client = StompClient(
    config: StompConfig.SockJS(
      url: '${AppConfig.baseUrl}/ws',
      reconnectDelay: const Duration(seconds: 5),
      heartbeatIncoming: const Duration(seconds: 15),
      heartbeatOutgoing: const Duration(seconds: 15),
      connectionTimeout: const Duration(seconds: 12),
      stompConnectHeaders: stompHeaders,
      beforeConnect: () async {
        final String tokenAtual =
            (await authService.getAccessToken())?.trim() ?? '';
        if (tokenAtual.isNotEmpty) {
          stompHeaders['Authorization'] = 'Bearer $tokenAtual';
        }
      },
      onConnect: (StompFrame frame) {
        if (!_ehConexaoAtual(generation)) return;
        ConnectionMonitor.instance.socket(false);
        connected = true;
        _onConnect(
          generation: generation,
          client: client,
          empresaId: empresaId,
        );
        if (!conexaoConcluida.isCompleted) {
          conexaoConcluida.complete();
        }
      },
      onWebSocketDone: () {
        if (_ehConexaoAtual(generation)) ConnectionMonitor.instance.socket(true);
      },
      onWebSocketError: (dynamic error) {
        if (!_ehConexaoAtual(generation)) return;
        debugPrint('Erro no WebSocket: $error');
        onStompErro?.call(error);
        ConnectionMonitor.instance.socket(true);
        onStompDesconectado?.call();
        if (!conexaoConcluida.isCompleted) {
          conexaoConcluida.complete();
        }
      },
      onDisconnect: (StompFrame frame) {
        if (!_ehConexaoAtual(generation)) return;
        debugPrint('WebSocket desconectado; aguardando reconexao automatica.');
        ConnectionMonitor.instance.socket(true);
        onStompDesconectado?.call();
      },
      onStompError: (StompFrame frame) {
        if (!_ehConexaoAtual(generation)) return;
        ConnectionMonitor.instance.socket(true);
        final Object erro = frame.body ?? 'Erro STOMP desconhecido';
        debugPrint('Erro STOMP: ${frame.body}');
        onStompErro?.call(erro);
        if (!conexaoConcluida.isCompleted) {
          conexaoConcluida.complete();
        }
      },
      onDebugMessage: (String msg) => debugPrint('DEBUG STOMP: $msg'),
    ),
  );

  _stompClient = client;
  client.activate();

  try {
    await conexaoConcluida.future.timeout(const Duration(seconds: 13));
  } on TimeoutException {
    debugPrint(
      'WebSocket ainda nao conectou; a reconexao automatica permanecera ativa.',
    );
  }
  // Sem WebSocket, ainda recupera os eventos da sessão por HTTP.
  if (!kIsWeb && !connected && _ehConexaoAtual(generation)) {
    unawaited(NotificacaoEventoSyncService().syncForLoggedUser());
  }
}

Future<void> reconnectStomp({String? idUnicoDaEmpresa}) async {
  _desativarClienteAtual(notificar: false);
  await Future<void>.delayed(const Duration(milliseconds: 100));
  await connectStomp(idUnicoDaEmpresa: idUnicoDaEmpresa);
}

void _onConnect({
  required int generation,
  required StompClient client,
  required String? empresaId,
}) {
  if (!_ehConexaoAtual(generation)) {
    return;
  }

  onStompConectado?.call();
  ControleRecebimento.iniciar();
  ControleRecebimento.invalidar();
  if (!kIsWeb) {
    unawaited(NotificacaoEventoSyncService().syncForLoggedUser());
  }

  final List<String> destinations = <String>[
    if (empresaId != null) '/topic/empresa/$empresaId/vendas',
    if (empresaId != null) '/topic/empresa/$empresaId/produtos',
    if (empresaId != null) '/topic/empresa/$empresaId/dashboard',
    if (empresaId != null) '/topic/empresa/$empresaId/regionalizacao',
    '/topic/system/assets',
      '/user/queue/autorizacoes',
    '/user/queue/chat-suporte',
    '/user/queue/financeiro',
    '/user/queue/permissoes',
    '/user/queue/data-venda',
    '/user/queue/auto-customer',
  ];

  for (final String destination in destinations) {
    _assinarDestino(
      client: client,
      generation: generation,
      destination: destination,
    );
  }

  if (empresaId != null) {
    _datasVenda.add(empresaId);
    _regionalChanges.add(empresaId);
  }
  unawaited(NovosAcessosService.instance.atualizar());
  unawaited(CustomerCompletions.sync());
  unawaited(ReviewIndex.sync());
  unawaited(NotificacaoEventoSyncService().sincronizarAvisosPermissoes());

  debugPrint('Conectado ao WebSocket em ${destinations.join(', ')}');
}

void _assinarDestino({
  required StompClient client,
  required int generation,
  required String destination,
}) {
  client.subscribe(
    destination: destination,
    callback: (StompFrame frame) {
      if (!_ehConexaoAtual(generation) ||
          !identical(_inboxInscrita, NotificacaoService().inbox)) {
        return;
      }

      final String? body = frame.body;

      if (body == null || body.isEmpty) return;

      try {
        final dynamic decoded = jsonDecode(body);
        final Map<String, dynamic> jsonBody =
            decoded is Map<String, dynamic>
                ? decoded
                : Map<String, dynamic>.from(decoded as Map);

        final company = _idUnicoDaEmpresaInscrita;
        if (destination == '/user/queue/data-venda') {
          if (company != null && jsonBody['tipoDeEvento'] == 'PREFERENCIA_DATA_VENDA') {
            _datasVenda.add(company);
          }
          return;
        }
        if (jsonBody['tipoDeEvento'] == 'DATA_VENDA_CONFIGURADA') {
          if (company != null && company == jsonBody['idUnicoDaEmpresa']) {
            _datasVenda.add(company);
          }
          return;
        }
        if (company != null && destination == '/topic/empresa/$company/regionalizacao') {
          if (jsonBody['tipoDeEvento'] == 'REGIONALIZACAO_ALTERADA') {
            _regionalChanges.add(company);
          }
          return;
        }
        if (destination == '/user/queue/financeiro') {
          final inbox=NotificacaoService().inbox;
          if(inbox==null||jsonBody['notificationRecipient']!=inbox.user)return;
          if(jsonBody['notificationCompany']!=inbox.company && jsonBody['etapa']!=4)return;
          unawaited(NotificacaoService().registrarPayloadPersistente(jsonBody));
          ControleRecebimento.invalidar();
          return;
        }
        if(destination=='/user/queue/chat-suporte' && jsonBody['tipoDeEvento']=='CHAT_SUPORTE_SOM'){
          if(!VisibilidadeChatSuporte.exibindo(jsonBody['conversationId']?.toString())){
            unawaited(playSupportAudio(jsonBody['sound']?.toString()??''));
          }
          return;
        }
        final filaAutorizacoes = destination == '/user/queue/autorizacoes';
        if (filaAutorizacoes != (jsonBody['tipoDeEvento'] == 'AUTORIZACAO_PRECO')) return;
        if (filaAutorizacoes) {
          if (pedidoDoAviso(jsonBody) == null || _inboxInscrita == null ||
              jsonBody['notificationRecipient'] != _inboxInscrita!.user) {return;}
          if (!_inboxInscrita!.acceptsPush(jsonBody)) {
            // Atualizar a fila consultando a API, sem misturar caixas de lojas diferentes.
            NotificacaoService().atualizarAutorizacoes();
            return;
          }
        }

        if (destination == '/user/queue/auto-customer') {
          if (jsonBody['idUnicoDaEmpresa'] == _inboxInscrita?.company) {
            if (jsonBody['review'] == true) {
              ReviewIndex.changed.add(_inboxInscrita!.company);
              unawaited(ReviewIndex.sync());
            } else {
              unawaited(CustomerCompletions.sync());
            }
          }
          return;
        }
        if (destination == '/user/queue/permissoes' && jsonBody['tipoDeEvento'] == 'COLABORADOR_INATIVO') {
          final inbox = NotificacaoService().inbox;
          if (inbox != null && inbox.acceptsPush(jsonBody)) revokedCompany.value = inbox.company;
          return;
        }
        if (destination == '/user/queue/permissoes' && jsonBody['tipoDeEvento'] == 'ACESSO_DESCOBERTO') {
          if (NotificacaoService().inbox?.acceptsPush(jsonBody) == true) {
            unawaited(NovosAcessosService.instance.atualizar());
          }
          return;
        }
        if (ehAvisoPermissoes(jsonBody) != (destination == '/user/queue/permissoes')) {
          return;
        }
        if (ehAvisoPermissoes(jsonBody)) {
          final inbox = NotificacaoService().inbox;
          if (inbox == null || jsonBody['notificationRecipient'] != inbox.user) return;
          if (jsonBody['notificationCompany'] != inbox.company) {
            return;
          }
        }
        final DateTime recebidoEm = DateTime.now().toUtc();
        final Map<String, dynamic> payload = <String, dynamic>{
          ...jsonBody,
          'recebidoEm': jsonBody['recebidoEmIso'] ?? recebidoEm.toIso8601String(),
          'recebidoEmIso':
              jsonBody['recebidoEmIso'] ?? recebidoEm.toIso8601String(),
          'canal': jsonBody['canal'] ?? 'WEBSOCKET',
        };

        final bool registrarComoNotificacao = _deveRegistrarComoNotificacao(
          payload,
        );
        if (registrarComoNotificacao) {
          NotificacaoService().registrarPayload(payload);
          if (ehAvisoPermissoes(payload)) {
            unawaited(NovosAcessosService.instance.atualizar());
            return;
          }
        }
        _stompMessageController.add({
          ...payload,
          'stompDestination': destination,
        });
        if (registrarComoNotificacao) {
          onMensagemRecebida?.call(payload);
        }
      } catch (error) {
        debugPrint('Erro ao converter mensagem do WebSocket: $error');
      }
    },
  );
}

bool _deveRegistrarComoNotificacao(Map<String, dynamic> payload) {
  if (_ehEventoSilencioso(payload)) {
    return false;
  }
  if (payload['destination']?.toString() != 'support.chat') {
    return true;
  }
  return payload['tipoDeEvento']?.toString() == 'CHAT_SUPORTE_NOVA_MENSAGEM';
}

bool _ehEventoSilencioso(Map<String, dynamic> payload) {
  final String tipo = payload['tipoDeEvento']?.toString() ?? '';
  return tipo == 'DASHBOARD_DESEMPENHO_ATUALIZADO' ||
      tipo == 'ASSETS_VERSION_CHANGED';
}

void disconnectStomp() {
  _desativarClienteAtual(notificar: true);
}

void _desativarClienteAtual({required bool notificar}) {
  final StompClient? client = _stompClient;
  final bool haviaCliente = client != null;

  ConnectionMonitor.instance.socket(false);
  ConnectionArt.instance.clear();
  _stompGeneration++;
  _stompClient = null;
  _stompInicializado = false;
  _stompDevePermanecerAtivo = false;
  _idUnicoDaEmpresaInscrita = null;

  try {
    client?.deactivate();
  } catch (error) {
    debugPrint('Erro ao desconectar WebSocket: $error');
  }

  if (haviaCliente && notificar) {
    onStompDesconectado?.call();
  }
}

bool isStompConnected() {
  return _stompInicializado && (_stompClient?.connected ?? false);
}

bool _ehConexaoAtual(int generation) {
  return _stompDevePermanecerAtivo && generation == _stompGeneration;
}

String? _normalizarEmpresaId(String? idUnicoDaEmpresa) {
  final String? empresaId = idUnicoDaEmpresa?.trim();
  if (empresaId == null || empresaId.isEmpty) {
    return null;
  }

  return empresaId;
}
