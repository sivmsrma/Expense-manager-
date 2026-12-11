import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../models/subscription_model.dart';
import '../utils/formatters.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._();

  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const String _channelId = 'finzy_subscription_reminders';
  static const String _channelName = 'Subscription Expiry Reminders';
  static const String _channelDescription =
      'Offline alerts before your OTT and recurring subscriptions expire.';

  bool get _isMobileSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> init() async {
    if (_initialized || !_isMobileSupported) return;
    try {
      tz_data.initializeTimeZones();
      try {
        final tzInfo = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
      }

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
        ),
      );
      _initialized = true;
    } catch (_) {
      // Safe no-op in headless/test environments without platform channels
    }
  }

  Future<bool> requestPermissions() async {
    if (!_isMobileSupported) return false;
    await init();
    if (!_initialized) return false;

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidImpl?.requestNotificationsPermission();
      return granted ?? false;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final iosImpl = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await iosImpl?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    return false;
  }

  NotificationDetails _notificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  Future<AndroidScheduleMode> _androidScheduleMode() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final canExact = await androidImpl?.canScheduleExactNotifications();
      if (canExact == true) {
        return AndroidScheduleMode.exactAllowWhileIdle;
      }
    } catch (_) {
      // Fallback to inexact alarm
    }
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> cancelSubscriptionReminders(int subscriptionId) async {
    if (!_isMobileSupported) return;
    await init();
    if (!_initialized) return;

    await _plugin.cancel(id: subscriptionId * 10 + 1);
    await _plugin.cancel(id: subscriptionId * 10 + 2);
  }

  Future<void> syncSubscriptionReminders(SubscriptionModel sub) async {
    if (!_isMobileSupported || sub.id == null) return;
    await init();
    if (!_initialized) return;

    final subId = sub.id!;
    await cancelSubscriptionReminders(subId);

    if (!sub.isActive || sub.remindDaysBefore < 0) return;

    final now = tz.TZDateTime.now(tz.local);
    final scheduleMode = await _androidScheduleMode();
    final details = _notificationDetails();

    // 1. Advance reminder (e.g. 3 days before expiry at 9:00 AM)
    if (sub.remindDaysBefore > 0) {
      final targetDate = sub.expiryDate.subtract(
        Duration(days: sub.remindDaysBefore),
      );
      final advanceAt = tz.TZDateTime(
        tz.local,
        targetDate.year,
        targetDate.month,
        targetDate.day,
        9,
        0,
      );
      if (advanceAt.isAfter(now)) {
        final daysWord = sub.remindDaysBefore == 1 ? 'day' : 'days';
        await _plugin.zonedSchedule(
          id: subId * 10 + 1,
          title: '${sub.name} expires in ${sub.remindDaysBefore} $daysWord',
          body:
              '${CurrencyFormatter.format(sub.amount)} • ${sub.billingCycleLabel} via ${sub.paymentMode}',
          scheduledDate: advanceAt,
          notificationDetails: details,
          androidScheduleMode: scheduleMode,
          payload: 'sub:$subId',
        );
      }
    }

    // 2. Expiry day morning reminder (at 9:00 AM)
    final expiryAt = tz.TZDateTime(
      tz.local,
      sub.expiryDate.year,
      sub.expiryDate.month,
      sub.expiryDate.day,
      9,
      0,
    );
    if (expiryAt.isAfter(now)) {
      await _plugin.zonedSchedule(
        id: subId * 10 + 2,
        title: '${sub.name} expires today',
        body:
            '${CurrencyFormatter.format(sub.amount)} due today — review or mark renewed in Finzy.',
        scheduledDate: expiryAt,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
        payload: 'sub:$subId',
      );
    }
  }

  Future<void> rescheduleAll(List<SubscriptionModel> subscriptions) async {
    if (!_isMobileSupported) return;
    await init();
    if (!_initialized) return;

    for (final sub in subscriptions) {
      await syncSubscriptionReminders(sub);
    }
  }

  Future<bool> sendTestNotification() async {
    if (!_isMobileSupported) return false;
    final granted = await requestPermissions();
    if (!_initialized) return false;

    await _plugin.show(
      id: 999999,
      title: 'Finzy Reminders Active',
      body:
          'Offline notifications are enabled for your OTT and subscription renewals.',
      notificationDetails: _notificationDetails(),
      payload: 'test',
    );
    return granted;
  }
}
