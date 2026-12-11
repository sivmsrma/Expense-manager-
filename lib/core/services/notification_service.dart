import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../models/subscription_model.dart';
import '../../models/transaction_model.dart';
import '../utils/formatters.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._();

  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const String _channelId = 'finzy_subscription_reminders';
  static const String _channelName = 'Finzy Financial Alerts';
  static const String _channelDescription =
      'Offline alerts for subscriptions, EMIs, card bills, budgets, and warranties.';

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
      // Safe no-op in headless/test environments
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
          title:
              '${sub.name} (${sub.entryKindLabel}) due in ${sub.remindDaysBefore} $daysWord',
          body:
              '${CurrencyFormatter.format(sub.amount)} • ${sub.billingCycleLabel} via ${sub.paymentMode}',
          scheduledDate: advanceAt,
          notificationDetails: details,
          androidScheduleMode: scheduleMode,
          payload: 'sub:$subId',
        );
      }
    }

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
        title: '${sub.name} (${sub.entryKindLabel}) is due today',
        body:
            '${CurrencyFormatter.format(sub.amount)} due today — review or mark paid in Finzy.',
        scheduledDate: expiryAt,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
        payload: 'sub:$subId',
      );
    }
  }

  Future<void> syncWarrantyReminder(TransactionModel txn) async {
    if (!_isMobileSupported || txn.id == null) return;
    await init();
    if (!_initialized) return;

    final baseId = 500000 + txn.id! * 10;
    await _plugin.cancel(id: baseId + 1);
    await _plugin.cancel(id: baseId + 2);

    final expiry = txn.warrantyExpiry;
    if (expiry == null) return;

    final now = tz.TZDateTime.now(tz.local);
    final scheduleMode = await _androidScheduleMode();
    final details = _notificationDetails();
    final itemName = txn.merchantName ?? txn.note ?? 'Product';

    final sevenDaysBefore = expiry.subtract(const Duration(days: 7));
    final warnAt = tz.TZDateTime(
      tz.local,
      sevenDaysBefore.year,
      sevenDaysBefore.month,
      sevenDaysBefore.day,
      9,
      0,
    );
    if (warnAt.isAfter(now)) {
      await _plugin.zonedSchedule(
        id: baseId + 1,
        title: '$itemName warranty expires in 7 days',
        body: 'Check your saved receipt in Finzy before warranty ends.',
        scheduledDate: warnAt,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
        payload: 'warranty:${txn.id}',
      );
    }

    final expiryAt = tz.TZDateTime(
      tz.local,
      expiry.year,
      expiry.month,
      expiry.day,
      9,
      0,
    );
    if (expiryAt.isAfter(now)) {
      await _plugin.zonedSchedule(
        id: baseId + 2,
        title: '$itemName warranty expires today',
        body: 'Warranty period ends today. View receipt in Finzy if needed.',
        scheduledDate: expiryAt,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
        payload: 'warranty:${txn.id}',
      );
    }
  }

  Future<void> cancelWarrantyReminder(int txnId) async {
    if (!_isMobileSupported) return;
    await init();
    if (!_initialized) return;
    final baseId = 500000 + txnId * 10;
    await _plugin.cancel(id: baseId + 1);
    await _plugin.cancel(id: baseId + 2);
  }

  Future<void> showBudgetAlert({
    required int categoryId,
    required String categoryName,
    required int percentUsed,
    required double spent,
    required double limit,
  }) async {
    if (!_isMobileSupported) return;
    await init();
    if (!_initialized) return;

    await _plugin.show(
      id: 700000 + categoryId,
      title: percentUsed >= 100
          ? '$categoryName budget exceeded ($percentUsed%)'
          : '$categoryName budget at $percentUsed%',
      body:
          'Spent ${CurrencyFormatter.format(spent)} of ${CurrencyFormatter.format(limit)} this month.',
      notificationDetails: _notificationDetails(),
      payload: 'budget:$categoryId',
    );
  }

  Future<void> rescheduleAll(
    List<SubscriptionModel> subscriptions, {
    List<TransactionModel> transactions = const [],
  }) async {
    if (!_isMobileSupported) return;
    await init();
    if (!_initialized) return;

    for (final sub in subscriptions) {
      await syncSubscriptionReminders(sub);
    }
    for (final txn in transactions) {
      if (txn.warrantyExpiry != null) {
        await syncWarrantyReminder(txn);
      }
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
          'Offline alerts are enabled for OTTs, EMIs, card bills, budgets & warranties.',
      notificationDetails: _notificationDetails(),
      payload: 'test',
    );
    return granted;
  }
}
