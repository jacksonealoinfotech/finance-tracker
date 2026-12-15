import 'dart:async';

import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// Service managing device-level local notifications, Android notification
/// channels, and scheduled reminders.
///
/// Does nothing on platforms other than Android, iOS and macOS.
class LocalNotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();

  // Not a broadcast stream: it keeps the tap that started the app until the
  // app listens.
  final _opened = StreamController<String>();

  bool get _isSupported =>
      !kIsWeb &&
      const {
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }.contains(defaultTargetPlatform);

  /// The payload of each notification that the user taps.
  Stream<String> get openedPayloads => _opened.stream;

  Future<void> initialize() async {
    if (!_isSupported) return;
    // The user is asked later, when turning on a reminder.
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: darwin,
        macOS: darwin,
      ),
      onDidReceiveNotificationResponse: _onTap,
    );

    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch != null && launch.didNotificationLaunchApp) {
      if (launch.notificationResponse case final response?) _onTap(response);
    }
  }

  void _onTap(NotificationResponse response) {
    if (response.payload case final payload? when payload.isNotEmpty) {
      _opened.add(payload);
    }
  }

  Future<bool> requestPermissions() async {
    if (!_isSupported) return false;
    final granted = switch (defaultTargetPlatform) {
      TargetPlatform.android =>
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission(),
      TargetPlatform.iOS =>
        await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true),
      _ =>
        await _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true),
    };
    return granted ?? false;
  }

  NotificationDetails _details(NotificationChannel channel) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.label,
          importance: Importance.high,
          priority: Priority.high,
          // Amounts stay hidden on a locked screen, if the phone is set so.
          visibility: NotificationVisibility.private,
        ),
        iOS: const DarwinNotificationDetails(),
        macOS: const DarwinNotificationDetails(),
      );

  Future<void> show({
    required int id,
    required String title,
    required String body,
    String? payload,
    NotificationChannel channel = NotificationChannel.general,
  }) async {
    if (!_isSupported) return;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _details(channel),
      payload: payload,
    );
  }

  /// Shows a notification at [at], or a little later when the phone is saving
  /// power. That way Android needs no permission for exact alarms.
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
    String? payload,
  }) async {
    if (!_isSupported) return;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      // The same moment in UTC, so no time zone database is needed.
      scheduledDate: tz.TZDateTime.from(at, tz.UTC),
      notificationDetails: _details(NotificationChannel.payments),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  /// Ids of the scheduled notifications that were not shown yet.
  Future<Set<int>> pendingIds() async {
    if (!_isSupported) return {};
    final pending = await _plugin.pendingNotificationRequests();
    return {for (final request in pending) request.id};
  }

  Future<void> cancel(int id) async {
    if (_isSupported) await _plugin.cancel(id: id);
  }

  Future<void> cancelAll() async {
    if (_isSupported) await _plugin.cancelAll();
  }
}
