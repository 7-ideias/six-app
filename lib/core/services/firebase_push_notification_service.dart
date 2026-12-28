import 'package:sixpos/core/services/operator_lock.dart';
import 'package:sixpos/core/services/visibilidade_chat_suporte.dart';
import 'dart:async';
import 'recent_request.dart';
import 'dart:convert';
import 'novos_acessos_service.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../firebase_options.dart';
import '../config/app_config.dart';
import 'auth_service.dart';
import 'http_client_factory.dart';
import 'notification_service.dart';
import 'notificacao_service.dart';
import 'push_navigation_service.dart';
import 'push_destination_resolver.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await FirebasePushNotificationService.initializeFirebaseIfConfigured();
  await FirebasePushNotificationService.registrarRemoteMessagePersistente(
    message,
  );
}

class FirebasePushNotificationService {
  FirebasePushNotificationService({
    AuthService? authService,
    http.Client? httpClient,
  }) : _authService = authService ?? AuthService(),
       _httpClient = httpClient ?? createHttpClient();

  static bool _firebaseInicializado = false;
  static bool _listenersConfigurados = false;
  static bool _backgroundHandlerRegistrado = false;
  static StreamSubscription<String>? _tokenRefreshSubscription;
  static Future<void>? _initializeOnAppStartFuture;

  final AuthService _authService;
  final http.Client _httpClient;

  static Future<bool> initializeFirebaseIfConfigured() async {
    if (kIsWeb) {
      return false;
    }

    if (_firebaseInicializado) {
      return true;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _firebaseInicializado = true;
      return true;
    } catch (e) {
      debugPrint(
        '[FirebasePushNotificationService] Falha ao inicializar Firebase: $e',
      );
      return false;
    }
  }

  static Future<void> initializeOnAppStart() {
    final Future<void>? atual = _initializeOnAppStartFuture;
    if (atual != null) {
      return atual;
    }

    final Future<void> inicializacao = _initializeOnAppStartInternal();
    _initializeOnAppStartFuture = inicializacao;
    return inicializacao.whenComplete(() {
      if (!_listenersConfigurados &&
          identical(_initializeOnAppStartFuture, inicializacao)) {
        _initializeOnAppStartFuture = null;
      }
    });
  }

  static Future<void> _initializeOnAppStartInternal() async {
    if (!await initializeBeforeRunApp()) {
      return;
    }

    if (_listenersConfigurados) {
      return;
    }

    // O toque que inicia o app pode chegar antes da restauração da sessão na UI.
    if (NotificacaoService().inbox == null) {
      await AuthService().restoreNotificationInbox();
    }

    await initNotifications(
      onPayloadTap: (Map<String, dynamic> payload) async {
        if (!_forAccount(payload)) return;
        await PushNavigationService().handlePayload(
          payload,
          source: PushNavigationSource.localNotificationTap,
          notificationId: _intValue(payload['notificationId']),
        );
      },
    );

    FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpenedApp);

    final RemoteMessage? initialMessage =
        await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _onInitialMessage(initialMessage);
    }

    _listenersConfigurados = true;
  }

  static Future<bool> initializeBeforeRunApp() async {
    if (!await initializeFirebaseIfConfigured()) {
      return false;
    }

    if (!_backgroundHandlerRegistrado) {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      _backgroundHandlerRegistrado = true;
    }

    return true;
  }

  static Future<void> detachInstallation() async {
    final inbox = NotificacaoService().inbox;
    try {
      await _tokenRefreshSubscription?.cancel();
      _tokenRefreshSubscription = null;
      final token = await AuthService().getAccessToken();
      if (token == null || inbox == null) return;
      final device = await OperatorLock.deviceId();
      final client = createHttpClient();
      try {
        await client
            .delete(
              Uri.parse(
                '${AppConfig.baseUrl}/private/api/notificacoes/push-token/$device',
              ),
              headers: {
                'Authorization': 'Bearer $token',
                if (inbox.company.isNotEmpty) 'idUnicoDaEmpresa': inbox.company,
              },
            )
            .timeout(const Duration(seconds: 4));
      } finally {
        client.close();
      }
    } catch (error) {
      debugPrint('Push detach: ${error.runtimeType}');
    } finally {
      try {
        if (Firebase.apps.isNotEmpty) {
          await FirebaseMessaging.instance.deleteToken().timeout(
            const Duration(seconds: 4),
          );
        }
      } catch (error) {
        debugPrint('FCM detach: ${error.runtimeType}');
      }
    }
  }

  Future<void> syncTokenForLoggedUser() async {
    final bool firebaseOk = await _inicializarFirebaseParaRegistro();
    if (!firebaseOk) {
      return;
    }

    _configurarListenersSemBloquear();

    await _solicitarPermissaoSemBloquearRegistro();

    final String? token = await _obterTokenFcm();
    if (token == null || token.trim().isEmpty) {
      debugPrint(
        '[FirebasePushNotificationService] Firebase não retornou token FCM.',
      );
      return;
    }

    await _registrarTokenNoBackend(token);

    _tokenRefreshSubscription ??= FirebaseMessaging.instance.onTokenRefresh
        .listen((String novoToken) {
          _registrarTokenNoBackend(novoToken);
        });
  }

  Future<bool> _inicializarFirebaseParaRegistro() async {
    try {
      final bool inicializado = await initializeFirebaseIfConfigured().timeout(
        const Duration(seconds: 8),
      );

      if (!inicializado) {
        debugPrint(
          '[FirebasePushNotificationService] Firebase não inicializado para registro.',
        );
      }

      return inicializado;
    } on TimeoutException {
      debugPrint(
        '[FirebasePushNotificationService] Tempo esgotado ao inicializar Firebase.',
      );
      return false;
    } catch (e) {
      debugPrint(
        '[FirebasePushNotificationService] Erro ao inicializar Firebase: $e',
      );
      return false;
    }
  }

  static void _configurarListenersSemBloquear() {
    if (_listenersConfigurados) {
      return;
    }

    unawaited(
      initializeOnAppStart().timeout(const Duration(seconds: 8)).catchError((
        Object e,
      ) {
        debugPrint(
          '[FirebasePushNotificationService] Listeners push não configurados: $e',
        );
      }),
    );
  }

  Future<void> _solicitarPermissaoSemBloquearRegistro() async {
    try {
      final NotificationSettings settings = await FirebaseMessaging.instance
          .requestPermission(alert: true, badge: true, sound: true)
          .timeout(const Duration(seconds: 10));
      final AuthorizationStatus authorizationStatus =
          settings.authorizationStatus;

      if (authorizationStatus == AuthorizationStatus.denied ||
          authorizationStatus.name == 'deniedPermanently') {
        debugPrint(
          '[FirebasePushNotificationService] Permissão de push negada.',
        );
      } else if (authorizationStatus != AuthorizationStatus.authorized &&
          authorizationStatus != AuthorizationStatus.provisional &&
          authorizationStatus != AuthorizationStatus.notDetermined) {
        debugPrint(
          '[FirebasePushNotificationService] Status de permissão não mapeado: $authorizationStatus',
        );
      }
    } on TimeoutException {
      debugPrint(
        '[FirebasePushNotificationService] Tempo esgotado ao solicitar permissão.',
      );
    } catch (e) {
      debugPrint(
        '[FirebasePushNotificationService] Falha ao solicitar permissão: $e',
      );
    }
  }

  Future<String?> _obterTokenFcm() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS) {
        final bool apnsDisponivel = await _aguardarTokenApns();
        if (!apnsDisponivel) {
          debugPrint(
            '[FirebasePushNotificationService] Token APNs ainda indisponivel.',
          );
          return null;
        }
      }

      return await FirebaseMessaging.instance.getToken().timeout(
        const Duration(seconds: 12),
      );
    } on TimeoutException {
      debugPrint(
        '[FirebasePushNotificationService] Tempo esgotado ao obter token Firebase.',
      );
      return null;
    } catch (e) {
      debugPrint(
        '[FirebasePushNotificationService] Erro ao obter token Firebase: $e',
      );
      return null;
    }
  }

  Future<bool> _aguardarTokenApns() async {
    for (int tentativa = 0; tentativa < 10; tentativa++) {
      final String? token = await FirebaseMessaging.instance.getAPNSToken();
      if (token != null && token.trim().isNotEmpty) {
        return true;
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    return false;
  }

  static final _registrations = RecentRequest<(Object, String), void>(
    const Duration(minutes: 2),
  );

  Future<void> _registrarTokenNoBackend(String token) async {
    final inbox = NotificacaoService().inbox;
    if (inbox == null || token.trim().isEmpty) return;
    try {
      await _registrations.run((
        inbox,
        token.trim(),
      ), () => _postToken(token.trim(), inbox));
    } catch (error) {
      debugPrint(
        '[FirebasePushNotificationService] Registro adiado: ${error.runtimeType}',
      );
    }
  }

  Future<void> _postToken(
    String tokenNormalizado,
    NotificationInbox inbox,
  ) async {
    final String? accessToken = await _authService.getAccessToken();
    final String idUnicoDaEmpresa = inbox.company;
    final bool ehSuper = await _authService.hasRealmRole('SUPER_USER');

    if (!identical(inbox, NotificacaoService().inbox) ||
        accessToken == null ||
        accessToken.trim().isEmpty ||
        (!ehSuper && idUnicoDaEmpresa.isEmpty)) {
      debugPrint(
        '[FirebasePushNotificationService] Token FCM aguardando sessão autenticada.',
      );
      throw StateError('Session changed');
    }

    final Uri uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/notificacoes/push-token',
    );

    final device = await OperatorLock.deviceId();
    if (!identical(inbox, NotificacaoService().inbox)) {
      throw StateError('Session changed');
    }
    final http.Response response = await _httpClient
        .post(
          uri,
          headers: <String, String>{
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
            if (idUnicoDaEmpresa.isNotEmpty)
              'idUnicoDaEmpresa': idUnicoDaEmpresa.trim(),
          },
          body: jsonEncode(<String, Object>{
            'token': tokenNormalizado,
            'dispositivo': device,
            'plataforma': _plataformaAtual(),
            'appVersion': '1.0.0',
            'multiempresa': !ehSuper,
          }),
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('HTTP ${response.statusCode}');
    }
  }

  static bool _forAccount(Map<String, dynamic> payload) =>
      NotificacaoService().inbox?.belongsToAccount(payload) == true;

  static bool _isForCurrentInbox(Map<String, dynamic> payload) =>
      NotificacaoService().inbox?.acceptsPush(payload) == true;

  static void _onForegroundMessage(RemoteMessage message) {
    final Map<String, dynamic> payload = _payloadFrom(message);
    if (!_forAccount(payload)) return;
    if (!_isForCurrentInbox(payload)) {
      unawaited(NotificacaoService().storeScopedPush(payload));
      if (!OperatorLock.instance.blocked) {
        unawaited(
          showNotification(
            _titleFrom(message),
            _bodyFrom(message),
            payload: jsonEncode(payload),
          ),
        );
      }
      return;
    }
    NotificacaoService().registrarPayload(payload);
    if (ehAvisoPermissoes(payload)) {
      unawaited(NovosAcessosService.instance.atualizar());
      return;
    }

    if (VisibilidadeChatSuporte.exibindo(idConversaDoAviso(payload))) return;
    final String title = _titleFrom(message);
    final String body = _bodyFrom(message);

    showNotification(title, body, payload: jsonEncode(payload));
  }

  static void registrarRemoteMessage(RemoteMessage message) {
    final payload = _payloadFrom(message);
    if (_isForCurrentInbox(payload)) {
      NotificacaoService().registrarPayload(payload);
    }
  }

  static Future<void> registrarRemoteMessagePersistente(
    RemoteMessage message,
  ) async {
    await AuthService().restoreNotificationInbox();
    final payload = _payloadFrom(message);
    if (message.notification == null &&
        payload['supportAgent'] == '1' &&
        _forAccount(payload) &&
        defaultTargetPlatform == TargetPlatform.android) {
      await initNotifications();
      await showNotification(
        _titleFrom(message),
        _bodyFrom(message),
        payload: jsonEncode(payload),
      );
    }
    await NotificacaoService().storeScopedPush(payload);
  }

  static Map<String, dynamic> _payloadFrom(RemoteMessage message) {
    return <String, dynamic>{
      ...message.data,
      if (message.data['supportAgent'] == '1')
        'takeOnOpen':
            message.actionIdentifier == 'take' &&
            message.data['supportTake'] == '1',
      'tipoDeEvento': message.data['tipoDeEvento'] ?? 'PUSH_FIREBASE',
      'titulo': _titleFrom(message),
      'mensagem': _bodyFrom(message),
      'canal': 'FIREBASE_PUSH',
      'recebidoEmIso':
          message.data['recebidoEmIso'] ??
          (message.sentTime ?? DateTime.now()).toUtc().toIso8601String(),
      if (message.messageId != null) 'messageId': message.messageId,
      if (message.sentTime != null)
        'sentTime': message.sentTime!.toIso8601String(),
    };
  }

  static void _onMessageOpenedApp(RemoteMessage message) {
    final Map<String, dynamic> payload = _payloadFrom(message);
    if (!_forAccount(payload)) return;
    unawaited(NotificacaoService().storeScopedPush(payload));
    unawaited(
      PushNavigationService().handlePayload(
        payload,
        source: PushNavigationSource.firebaseNotificationTap,
      ),
    );
  }

  static void _onInitialMessage(RemoteMessage message) {
    final Map<String, dynamic> payload = _payloadFrom(message);
    if (!_forAccount(payload)) return;
    unawaited(NotificacaoService().storeScopedPush(payload));
    unawaited(
      PushNavigationService().handlePayload(
        payload,
        source: PushNavigationSource.firebaseInitialMessage,
      ),
    );
  }

  static String _titleFrom(RemoteMessage message) {
    final String? notificationTitle = message.notification?.title;
    final Object? dataTitle = message.data['titulo'] ?? message.data['title'];
    return _textoOuPadrao(
      notificationTitle ?? dataTitle?.toString(),
      'Mensagem recebida',
    );
  }

  static String _bodyFrom(RemoteMessage message) {
    final String? notificationBody = message.notification?.body;
    final Object? dataBody = message.data['mensagem'] ?? message.data['body'];
    return _textoOuPadrao(
      notificationBody ?? dataBody?.toString(),
      'Você recebeu uma nova atualização do Six.',
    );
  }

  static String _textoOuPadrao(String? value, String fallback) {
    final String? text = value?.trim();
    if (text == null || text.isEmpty) {
      return fallback;
    }
    return text;
  }

  static String _plataformaAtual() {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'ANDROID';
      case TargetPlatform.iOS:
        return 'IOS';
      default:
        return 'MOBILE';
    }
  }

  static int? _intValue(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value == null) {
      return null;
    }
    return int.tryParse(value.toString());
  }
}
