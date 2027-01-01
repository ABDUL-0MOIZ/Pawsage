import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/entities/vaccination_record.dart';

/// S1-16: schedules local Android reminders for vaccination due dates.
class VaccinationReminderService {
  VaccinationReminderService._();

  static final VaccinationReminderService instance =
      VaccinationReminderService._();

  static const _payloadPrefix = 'pawsage-vaccination';
  static const _channelId = 'vaccination_reminders';
  static const _channelName = 'Vaccination reminders';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void> Function(String petId)? _onNotificationTap;
  bool _initialized = false;

  Future<String?> initialize({
    required Future<void> Function(String petId) onNotificationTap,
  }) async {
    if (_initialized) {
      _onNotificationTap = onNotificationTap;
      return null;
    }

    _onNotificationTap = onNotificationTap;
    timezone_data.initializeTimeZones();

    try {
      final deviceTimezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(deviceTimezone.identifier));
    } catch (_) {
      // Keep timezone package's default location if device lookup is unavailable.
    }

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _plugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _handleNotificationResponse,
    );
    _initialized = true;

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp == true) {
      return _petIdFromPayload(launchDetails?.notificationResponse?.payload);
    }
    return null;
  }

  Future<void> _handleNotificationResponse(
    NotificationResponse response,
  ) async {
    final petId = _petIdFromPayload(response.payload);
    if (petId == null) return;
    await _onNotificationTap?.call(petId);
  }

  String? _petIdFromPayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    final parts = payload.split('|');
    if (parts.length != 3 || parts.first != _payloadPrefix) return null;
    return parts[1].isEmpty ? null : parts[1];
  }

  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    return await android.requestNotificationsPermission() ?? false;
  }

  Future<int> syncReminders(
    List<VaccinationRecord> records, {
    required bool requestPermission,
  }) async {
    if (!_initialized) {
      throw StateError('Vaccination reminders have not been initialized.');
    }

    if (requestPermission && !await this.requestPermission()) return 0;

    final pending = await _plugin.pendingNotificationRequests();
    for (final notification in pending) {
      if (notification.payload?.startsWith('$_payloadPrefix|') == true) {
        await _plugin.cancel(notification.id);
      }
    }

    var scheduledCount = 0;
    final now = tz.TZDateTime.now(tz.local);

    for (final record in records) {
      final dueDate = record.nextDueDate;
      if (dueDate == null) continue;

      final reminderTime = tz.TZDateTime(
        tz.local,
        dueDate.year,
        dueDate.month,
        dueDate.day,
        9,
      );
      if (!reminderTime.isAfter(now)) continue;

      final notificationId = _stableNotificationId(record.id);
      await _plugin.zonedSchedule(
        notificationId,
        'Vaccination due today',
        '${record.petName} is due for ${record.vaccineName}.',
        reminderTime,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription:
                'Reminders for your pets’ upcoming vaccination doses.',
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.reminder,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: '$_payloadPrefix|${record.petId}|${record.id}',
      );
      scheduledCount++;
    }

    return scheduledCount;
  }

  int _stableNotificationId(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }
}
