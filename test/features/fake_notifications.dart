import 'dart:async';

import 'package:finanace_tracker/core/notifications/notification_service.dart';

/// Remembers what the phone would show.
class FakeNotifications implements NotificationService {
  final Map<int, ({String title, String body, DateTime at, String? payload})>
  scheduled = {};
  final Map<int, ({String title, String body, String? payload})> shown = {};
  int showCount = 0;
  final opened = StreamController<String>();
  int permissionRequests = 0;

  @override
  Stream<String> get openedPayloads => opened.stream;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    NotificationChannel channel = NotificationChannel.general,
  }) async {
    showCount++;
    shown[id] = (title: title, body: body, payload: payload);
  }

  @override
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime at,
    String? payload,
  }) async =>
      scheduled[id] = (title: title, body: body, at: at, payload: payload);

  @override
  Future<Set<int>> getScheduledIds() async => scheduled.keys.toSet();

  @override
  Future<void> cancelNotification(int id) async {
    scheduled.remove(id);
    shown.remove(id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
