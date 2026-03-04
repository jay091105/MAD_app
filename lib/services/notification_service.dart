import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../config/routes.dart';

/// Notification handling for local + FCM notifications.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final navigatorKey = GlobalKey<NavigatorState>();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localPlugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const _channel = AndroidNotificationChannel(
    'visiscan_default',
    'VisiScan Alerts',
    description: 'General notifications for VisiScan',
    importance: Importance.high,
  );

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    tz.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _localPlugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (resp) {
        _handleNotificationTap(resp.payload);
      },
    );

    await _createAndroidChannel();

    await requestPermissions();

    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpen);

    final initialMsg = await _messaging.getInitialMessage();
    if (initialMsg != null) {
      _handleMessageOpen(initialMsg);
    }
  }

  Future<void> requestPermissions() async {
    await _messaging.requestPermission(alert: true, badge: true, sound: true);
  }

  Future<void> showCardSavedNotification() async {
    await _showLocalNotification(
      title: 'Card Saved',
      body: 'Business card saved successfully',
      payload: Routes.saved,
    );
  }

  Future<void> scheduleReviewReminder({
    Duration after = const Duration(hours: 24),
  }) async {
    final scheduled = tz.TZDateTime.now(tz.local).add(after);
    await _localPlugin.zonedSchedule(
      1,
      'Reminder',
      'Review your saved business cards',
      scheduled,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: Routes.saved,
      matchDateTimeComponents: null,
    );
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    await _localPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title'] ?? 'VisiScan';
    final body = notification?.body ?? message.data['body'] ?? 'You have an update';
    final payload = message.data['route'] ?? message.data['payload'];
    await _showLocalNotification(title: title, body: body, payload: payload);
  }

  void _handleMessageOpen(RemoteMessage message) {
    final route = message.data['route'] ?? message.data['payload'];
    _handleNotificationTap(route);
  }

  void _handleNotificationTap(String? payload) {
    final nav = navigatorKey.currentState;
    if (nav == null) return;

    if (payload == Routes.saved) {
      nav.pushNamedAndRemoveUntil(Routes.saved, (route) => route.isFirst);
    }
  }

  Future<void> _createAndroidChannel() async {
    final android = _localPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_channel);
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}
