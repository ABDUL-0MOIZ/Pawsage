import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Shows local alerts when an owner's appointment status changes in Realtime.
class AppointmentNotificationService {
  AppointmentNotificationService._();

  static final AppointmentNotificationService instance =
      AppointmentNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _permissionRequested = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
         defaultTargetPlatform != TargetPlatform.iOS)) return;

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _plugin.initialize(settings);
    _initialized = true;
  }

  Future<void> requestPermission() async {
    if (!_initialized || _permissionRequested) return;
    _permissionRequested = true;

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
  }

  Future<void> showStatusUpdate({
    required String requestId,
    required String status,
  }) async {
    if (!_initialized) return;

    final message = switch (status) {
      'accepted' => 'Your veterinarian accepted your consultation request.',
      'declined' => 'Your veterinarian declined your consultation request.',
      'completed' => 'Your consultation has been marked as completed.',
      _ => null,
    };
    if (message == null) return;

    await _plugin.show(
      _notificationId(requestId, status),
      'Appointment update',
      message,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'appointment_updates',
          'Appointment updates',
          channelDescription:
              'Alerts when a veterinarian updates an appointment request.',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  int _notificationId(String requestId, String status) {
    final value = '$requestId-$status';
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }
}
