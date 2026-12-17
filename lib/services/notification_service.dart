import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static const _channelId  = 'audioforge_daily';
  static const _notifId    = 1;

  static Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: android));
  }

  static Future<void> scheduleDaily() async {
    final status = await Permission.notification.request();
    if (!status.isGranted) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        'Daily Reminder',
        channelDescription: 'Daily AudioForge reminder',
        importance: Importance.low,
        priority: Priority.low,
        showWhen: false,
      ),
    );

    await _plugin.periodicallyShow(
      _notifId,
      'AudioForge',
      'Process audio offline, without limits. Tap to open.',
      RepeatInterval.daily,
      details,
      androidScheduleMode: AndroidScheduleMode.inexact,
    );
  }

  static Future<void> cancel() => _plugin.cancel(_notifId);
}
