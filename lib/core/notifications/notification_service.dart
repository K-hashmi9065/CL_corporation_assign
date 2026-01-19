import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:lc_corp_assign/features/medicine/domain/entities/medicine.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    // Initialize timezones
    tz.initializeTimeZones();
    final dynamic timeZoneName = await FlutterTimezone.getLocalTimezone();
    print('🌍 Device timezone: $timeZoneName');

    try {
      final location = tz.getLocation(timeZoneName);
      tz.setLocalLocation(location);
      print('✅ Timezone set successfully to: ${tz.local.name}');
      print(
        '   Current time in local timezone: ${tz.TZDateTime.now(tz.local)}',
      );
    } catch (e) {
      print('❌ Error setting timezone $timeZoneName: $e');
      // Try common India timezone names
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
        print('✅ Fallback: Set timezone to Asia/Kolkata');
      } catch (e2) {
        print('❌ Failed to set Asia/Kolkata, using UTC');
        tz.setLocalLocation(tz.getLocation('UTC'));
      }
    }

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // For iOS permissions, we might need more setup, but simplifying for now
    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsDarwin,
        );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (details) {
        // Handle notification tap
      },
    );

    // Create notification channel explicitly on Android
    await _createNotificationChannel();
  }

  Future<void> _createNotificationChannel() async {
    if (Platform.isAndroid) {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'medicine_reminders_channel_critical', // Same ID as in notifications
        'Medicine Reminders',
        description: 'Critical notifications for medicine reminders',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );

      final androidImplementation = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      await androidImplementation?.createNotificationChannel(channel);
    }
  }

  Future<void> requestPermissions() async {
    // Request permissions
    if (Platform.isAndroid) {
      final androidImplementation = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      await androidImplementation?.requestNotificationsPermission();
      await androidImplementation?.requestExactAlarmsPermission();
    } else if (Platform.isIOS) {
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    }
  }

  Future<void> scheduleNotification(Medicine medicine) async {
    final now = tz.TZDateTime.now(tz.local);
    print('🔔 Scheduling notification for ${medicine.name} at $now');

    for (var schedule in medicine.schedules) {
      // Create a time for today at the requested hour/minute
      var scheduledDate = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        schedule.time.hour,
        schedule.time.minute,
      );

      print(
        '   Schedule: ${schedule.dose} at ${schedule.time.hour}:${schedule.time.minute}',
      );
      print('   Initially scheduled for: $scheduledDate');
      print('   Notification ID: ${schedule.notificationId}');

      // If the time has already passed today, start from tomorrow
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
        print('   ⏭ Time passed, rescheduled to tomorrow: $scheduledDate');
      } else {
        print('   ✅ Scheduled for today: $scheduledDate');
      }

      // Schedule ONE daily repeating notification
      await flutterLocalNotificationsPlugin.zonedSchedule(
        schedule.notificationId,
        'Medicine Reminder',
        'It\'s time to take ${medicine.name} (${schedule.dose})',
        scheduledDate,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'medicine_reminders_channel_critical',
            'Medicine Reminders',
            channelDescription: 'Critical notifications for medicine reminders',
            importance: Importance.max,
            priority: Priority.max,
            ticker: 'Time to take your medicine',
            fullScreenIntent: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            interruptionLevel: InterruptionLevel.critical,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        matchDateTimeComponents: DateTimeComponents.time, // Repeat daily
      );

      print('   🔁 Daily repeating notification scheduled');
    }

    print('✅ Notification scheduling complete for ${medicine.name}');
  }

  Future<void> cancelNotification(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id);
  }

  // Test method to verify notifications work
  Future<void> showTestNotification() async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'medicine_reminders_channel_critical',
          'Medicine Reminders',
          channelDescription: 'Critical notifications for medicine reminders',
          importance: Importance.max,
          priority: Priority.high,
          ticker: 'Test notification',
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await flutterLocalNotificationsPlugin.show(
      999999, // Test ID
      'Test Notification',
      'If you see this, notifications are working!',
      details,
    );
  }

  // Debug method to check pending notifications
  Future<void> getPendingNotifications() async {
    final pending = await flutterLocalNotificationsPlugin
        .pendingNotificationRequests();
    for (var notification in pending) {
      print(
        "ID: ${notification.id}, Title: ${notification.title}, Body: ${notification.body}",
      );
    }
  }

  // Get pending notifications list for UI
  Future<List<PendingNotificationRequest>> getPendingNotificationsList() async {
    return await flutterLocalNotificationsPlugin.pendingNotificationRequests();
  }
}
