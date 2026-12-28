import 'package:sixpos/core/services/operator_lock.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

typedef NotificationPayloadTapHandler =
    FutureOr<void> Function(Map<String, dynamic> payload);

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

const AndroidNotificationChannel sixNotificationChannel =
    AndroidNotificationChannel(
      'six_push_channel',
      'Six Push',
      description: 'Notificações operacionais do Six',
      importance: Importance.high,
    );

NotificationPayloadTapHandler? _notificationPayloadTapHandler;
bool _notificationLaunchPayloadHandled = false;

Future<void> initNotifications({
  NotificationPayloadTapHandler? onPayloadTap,
}) async {
  _notificationPayloadTapHandler = onPayloadTap;

  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('ic_stat_notify');

  final lang = PlatformDispatcher.instance.locale.languageCode;
  final DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
    notificationCategories: [
      DarwinNotificationCategory(
        'SIX_SUPPORT',
        actions: [
          DarwinNotificationAction.plain(
            'view',
            supportLabel(lang, false),
            options: {DarwinNotificationActionOption.foreground},
          ),
          DarwinNotificationAction.plain(
            'take',
            supportLabel(lang, true),
            options: {
              DarwinNotificationActionOption.foreground,
              DarwinNotificationActionOption.authenticationRequired,
            },
          ),
        ],
      ),
    ],
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
  );

  final InitializationSettings initSettings = InitializationSettings(
    android: androidSettings,
    iOS: iosSettings,
  );

  await flutterLocalNotificationsPlugin.initialize(
    initSettings,
    onDidReceiveNotificationResponse: _onDidReceiveNotificationResponse,
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(sixNotificationChannel);

  if (onPayloadTap != null) await _consumeLaunchPayloadIfNeeded();
}

String supportLabel(String lang, bool take) => switch (lang) {
  'es' => take ? 'Asumir' : 'Ver',
  'en' => take ? 'Take request' : 'View',
  _ => take ? 'Assumir' : 'Visualizar',
};

Future<void> showNotification(
  String title,
  String body, {
  String? payload,
}) async {
  if (OperatorLock.instance.blocked) return;
  final data =
      payload != null && payload.trimLeft().startsWith('{')
          ? _notificationData(payload)
          : const <String, dynamic>{};
  final take = data['supportTake'] == '1';
  final lang = PlatformDispatcher.instance.locale.languageCode;
  final sound = data['supportSound']?.toString();
  final custom = const {
    'six_new',
    'six_message',
    'six_reminder',
    'six_priority',
    'six_critical',
  }.contains(sound);
  final androidDetails = AndroidNotificationDetails(
    custom ? sound! : 'six_push_channel',
    custom ? 'Six · ${sound!.split('_').last}' : 'Six Push',
    sound: custom ? RawResourceAndroidNotificationSound(sound!) : null,
    actions:
        take
            ? [
              AndroidNotificationAction(
                'view',
                supportLabel(lang, false),
                showsUserInterface: true,
              ),
              AndroidNotificationAction(
                'take',
                supportLabel(lang, true),
                showsUserInterface: true,
              ),
            ]
            : null,
    channelDescription: 'Notificações operacionais do Six',
    importance: Importance.max,
    priority: Priority.high,
    icon: 'ic_stat_notify',
  );

  final iosDetails = DarwinNotificationDetails(
    categoryIdentifier: take ? 'SIX_SUPPORT' : null,
    sound: custom ? '$sound.wav' : null,
    presentAlert: true,
    presentBadge: true,
    presentSound: true,
  );

  final NotificationDetails generalNotificationDetails = NotificationDetails(
    android: androidDetails,
    iOS: iosDetails,
  );

  await flutterLocalNotificationsPlugin.show(
    data['supportAgent'] == '1'
        ? (data['conversationId'].hashCode & 0x7fffffff)
        : DateTime.now().millisecondsSinceEpoch ~/ 1000,
    title,
    body,
    generalNotificationDetails,
    payload: payload,
  );
}

void _onDidReceiveNotificationResponse(NotificationResponse response) {
  unawaited(
    _dispatchPayload(
      response.payload,
      action: response.actionId,
      notificationId: response.id,
    ),
  );
}

Future<void> _consumeLaunchPayloadIfNeeded() async {
  if (_notificationLaunchPayloadHandled) {
    return;
  }

  final NotificationAppLaunchDetails? launchDetails =
      await flutterLocalNotificationsPlugin.getNotificationAppLaunchDetails();
  if (launchDetails?.didNotificationLaunchApp != true) {
    return;
  }

  _notificationLaunchPayloadHandled = true;
  await _dispatchPayload(
    launchDetails?.notificationResponse?.payload,
    action: launchDetails?.notificationResponse?.actionId,
    notificationId: launchDetails?.notificationResponse?.id,
  );
}

Future<void> _dispatchPayload(
  String? rawPayload, {
  String? action,
  int? notificationId,
}) async {
  final NotificationPayloadTapHandler? handler = _notificationPayloadTapHandler;
  if (handler == null) {
    return;
  }

  final String text = rawPayload?.trim() ?? '';
  if (text.isEmpty) {
    return;
  }

  try {
    final dynamic decoded = jsonDecode(text);
    if (decoded is! Map) {
      return;
    }
    final Map<String, dynamic> payload = Map<String, dynamic>.from(decoded);
    if (payload['supportAgent'] == '1') {
      payload['takeOnOpen'] = action == 'take' && payload['supportTake'] == '1';
    }
    if (notificationId != null && payload['notificationId'] == null) {
      payload['notificationId'] = notificationId;
    }
    await Future<void>.sync(() => handler(payload));
  } catch (error) {
    debugPrint(
      '[NotificationService] Nao foi possivel processar payload local: $error',
    );
  }
}

Map<String, dynamic> _notificationData(String payload) {
  try {
    return jsonDecode(payload) as Map<String, dynamic>;
  } catch (_) {
    return {};
  }
}
