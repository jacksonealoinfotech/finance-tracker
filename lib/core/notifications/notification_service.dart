/// The kinds of notifications, which Android lets the user switch off one by
/// one. Never change a released [id].
enum NotificationChannel {
  general('default_channel', 'Default Notifications'),
  payments('payment_reminders', 'Payment reminders'),
  budgets('budget_alerts', 'Budget alerts');

  NotificationChannel(this.id, this.label);

  final String id;

  /// Shown in the phone settings.
  final String label;
}

/// Abstract facade unifying local notifications and remote push notifications.
abstract interface class NotificationService {
  /// Initializes notification services and listeners.
  Future<void> initialize();

  /// Requests user permission to show notifications.
  Future<bool> requestPermission();

  /// Displays an immediate local notification.
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    NotificationChannel channel = NotificationChannel.general,
  });

  /// Displays a local notification at a later moment. Replaces the one that
  /// has the same [id].
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime at,
    String? payload,
  });

  /// Ids of the scheduled notifications that were not shown yet.
  Future<Set<int>> getScheduledIds();

  /// The payload of each notification that the user taps, also the one that
  /// started the app. Listen only once.
  Stream<String> get openedPayloads;

  /// Cancels an active or scheduled notification by [id].
  Future<void> cancelNotification(int id);

  /// Cancels all notifications.
  Future<void> cancelAll();

  /// Retrieves the current push notification device token (FCM).
  Future<String?> getDeviceToken();

  /// Subscribes to a broadcast notification topic.
  Future<void> subscribeToTopic(String topic);

  /// Unsubscribes from a broadcast notification topic.
  Future<void> unsubscribeFromTopic(String topic);
}
