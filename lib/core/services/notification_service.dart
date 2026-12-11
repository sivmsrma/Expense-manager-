import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../models/subscription_model.dart';
import '../../models/transaction_model.dart';
import '../../models/voucher_model.dart';
import '../db/daos/notification_log_dao.dart';
import '../utils/formatters.dart';

class PlannedVoucherNotification {
  final int id;
  final DateTime scheduledAt;
  final String title;
  final String body;
  final String payload;

  const PlannedVoucherNotification({
    required this.id,
    required this.scheduledAt,
    required this.title,
    required this.body,
    required this.payload,
  });
}

class NotificationService {
  static final NotificationService instance = NotificationService._();

  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final NotificationLogDao _logDao = NotificationLogDao();

  bool _initialized = false;

  static const int maxNotificationsPerTopicPerDay = 2;
  static const int _voucherIdBase = 800000;
  static const int _voucherIdMax = 801000;

  static const String _channelId = 'finzy_subscription_reminders';
  static const String _channelName = 'Finzy Financial Alerts';
  static const String _channelDescription =
      'Offline alerts for vouchers, subscriptions, EMIs, card bills, budgets, and warranties.';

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

  Future<void> syncSubscriptionReminders(
    SubscriptionModel sub, {
    Map<String, int>? topicDayCounts,
  }) async {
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
      final dayKey = NotificationLogDao.dayKeyFor(targetDate);
      final used = topicDayCounts?[dayKey] ?? 0;
      final advanceAt = tz.TZDateTime(
        tz.local,
        targetDate.year,
        targetDate.month,
        targetDate.day,
        9,
        0,
      );
      if (advanceAt.isAfter(now) && used < maxNotificationsPerTopicPerDay) {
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
        if (topicDayCounts != null) {
          topicDayCounts[dayKey] = used + 1;
        }
      }
    }

    final expiryDayKey = NotificationLogDao.dayKeyFor(sub.expiryDate);
    final expiryUsed = topicDayCounts?[expiryDayKey] ?? 0;
    final expiryAt = tz.TZDateTime(
      tz.local,
      sub.expiryDate.year,
      sub.expiryDate.month,
      sub.expiryDate.day,
      9,
      0,
    );
    if (expiryAt.isAfter(now) && expiryUsed < maxNotificationsPerTopicPerDay) {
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
      if (topicDayCounts != null) {
        topicDayCounts[expiryDayKey] = expiryUsed + 1;
      }
    }
  }

  Future<void> syncWarrantyReminder(
    TransactionModel txn, {
    Map<String, int>? topicDayCounts,
  }) async {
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
    final warnKey = NotificationLogDao.dayKeyFor(sevenDaysBefore);
    final warnUsed = topicDayCounts?[warnKey] ?? 0;
    final warnAt = tz.TZDateTime(
      tz.local,
      sevenDaysBefore.year,
      sevenDaysBefore.month,
      sevenDaysBefore.day,
      9,
      0,
    );
    if (warnAt.isAfter(now) && warnUsed < maxNotificationsPerTopicPerDay) {
      await _plugin.zonedSchedule(
        id: baseId + 1,
        title: '$itemName warranty expires in 7 days',
        body: 'Check your saved receipt in Finzy before warranty ends.',
        scheduledDate: warnAt,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
        payload: 'warranty:${txn.id}',
      );
      if (topicDayCounts != null) {
        topicDayCounts[warnKey] = warnUsed + 1;
      }
    }

    final expiryKey = NotificationLogDao.dayKeyFor(expiry);
    final expiryUsed = topicDayCounts?[expiryKey] ?? 0;
    final expiryAt = tz.TZDateTime(
      tz.local,
      expiry.year,
      expiry.month,
      expiry.day,
      9,
      0,
    );
    if (expiryAt.isAfter(now) && expiryUsed < maxNotificationsPerTopicPerDay) {
      await _plugin.zonedSchedule(
        id: baseId + 2,
        title: '$itemName warranty expires today',
        body: 'Warranty period ends today. View receipt in Finzy if needed.',
        scheduledDate: expiryAt,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
        payload: 'warranty:${txn.id}',
      );
      if (topicDayCounts != null) {
        topicDayCounts[expiryKey] = expiryUsed + 1;
      }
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

  /// Plans voucher & coupon expiry notifications starting 3 days before expiry
  /// (`remindDaysBefore` days before, defaulting to 3) down to the expiry date,
  /// strictly capped at [maxNotificationsPerTopicPerDay] (2) notifications per
  /// day for the `vouchers` topic (9:00 AM and 6:00 PM slots).
  static List<PlannedVoucherNotification> buildVoucherReminderPlan(
    List<VoucherModel> vouchers,
    DateTime fromTime, {
    int horizonDays = 60,
    int todayAlreadySent = 0,
  }) {
    final activeVouchers = vouchers.where((v) => v.isActive).toList();
    if (activeVouchers.isEmpty) return const [];

    final plan = <PlannedVoucherNotification>[];
    final todayDate = DateTime(fromTime.year, fromTime.month, fromTime.day);
    const slotHours = [9, 18];

    for (var dayOffset = 0; dayOffset <= horizonDays; dayOffset++) {
      final dayDate = todayDate.add(Duration(days: dayOffset));
      final dueOnDay = <({VoucherModel voucher, int daysLeft})>[];

      for (final v in activeVouchers) {
        final expiryDay = DateTime(
          v.expiryDate.year,
          v.expiryDate.month,
          v.expiryDate.day,
        );
        final daysLeft = expiryDay.difference(dayDate).inDays;
        final leadDays = v.remindDaysBefore.clamp(0, 30);
        if (daysLeft >= 0 && daysLeft <= leadDays) {
          dueOnDay.add((voucher: v, daysLeft: daysLeft));
        }
      }

      if (dueOnDay.isEmpty) continue;
      dueOnDay.sort((a, b) => a.daysLeft.compareTo(b.daysLeft));

      final remainingCapToday = dayOffset == 0
          ? (maxNotificationsPerTopicPerDay - todayAlreadySent)
              .clamp(0, maxNotificationsPerTopicPerDay)
          : maxNotificationsPerTopicPerDay;
      if (remainingCapToday == 0) continue;

      var scheduledForDay = 0;
      for (var slot = 0; slot < slotHours.length; slot++) {
        if (scheduledForDay >= remainingCapToday) break;
        final scheduledAt = DateTime(
          dayDate.year,
          dayDate.month,
          dayDate.day,
          slotHours[slot],
          0,
        );
        if (!scheduledAt.isAfter(fromTime)) continue;

        final isEvening = slot == 1;
        final String title;
        final String body;
        if (dueOnDay.length == 1) {
          final first = dueOnDay.first;
          final v = first.voucher;
          final whenLabel = first.daysLeft == 0
              ? 'expires today'
              : first.daysLeft == 1
                  ? 'expires tomorrow'
                  : 'expires in ${first.daysLeft} days';
          title = isEvening
              ? 'Reminder: ${v.brand} voucher $whenLabel'
              : '${v.brand} (${v.benefitSummary}) $whenLabel';
          final codeText = (v.code != null && v.code!.trim().isNotEmpty)
              ? 'Code: ${v.code!.trim()} • '
              : '';
          body = '$codeText${v.title}. Open Finzy to copy or mark redeemed.';
        } else {
          final topSoonest = dueOnDay.first;
          final names = dueOnDay
              .take(3)
              .map((e) => e.voucher.brand)
              .toSet()
              .join(', ');
          title = isEvening
              ? 'Evening check: ${dueOnDay.length} vouchers expiring soon'
              : '${dueOnDay.length} vouchers & coupons expiring soon';
          final urgentSuffix = topSoonest.daysLeft == 0
              ? 'Next expires today'
              : 'Soonest in ${topSoonest.daysLeft} day${topSoonest.daysLeft == 1 ? '' : 's'}';
          body = '$names • $urgentSuffix. Tap to redeem before expiry.';
        }

        plan.add(
          PlannedVoucherNotification(
            id: _voucherIdBase + dayOffset * 2 + slot,
            scheduledAt: scheduledAt,
            title: title,
            body: body,
            payload: 'vouchers',
          ),
        );
        scheduledForDay++;
      }
    }

    return plan;
  }

  Future<void> syncVoucherReminders(List<VoucherModel> vouchers) async {
    if (!_isMobileSupported) return;
    await init();
    if (!_initialized) return;

    final pending = await _plugin.pendingNotificationRequests();
    for (final req in pending) {
      if (req.id >= _voucherIdBase && req.id < _voucherIdMax) {
        await _plugin.cancel(id: req.id);
      }
    }

    final now = DateTime.now();
    final sentToday = await _logDao.getCountForDay('vouchers', now);
    final plan = buildVoucherReminderPlan(
      vouchers,
      now,
      todayAlreadySent: sentToday,
    );
    if (plan.isEmpty) return;

    final scheduleMode = await _androidScheduleMode();
    final details = _notificationDetails();

    for (final item in plan) {
      final scheduledTz = tz.TZDateTime(
        tz.local,
        item.scheduledAt.year,
        item.scheduledAt.month,
        item.scheduledAt.day,
        item.scheduledAt.hour,
        item.scheduledAt.minute,
      );
      await _plugin.zonedSchedule(
        id: item.id,
        title: item.title,
        body: item.body,
        scheduledDate: scheduledTz,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
        payload: item.payload,
      );
    }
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

    final allowed = await _logDao.tryConsumeDailySlot(
      'budget_$categoryId',
      maxPerDay: maxNotificationsPerTopicPerDay,
    );
    if (!allowed) return;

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
    List<VoucherModel> vouchers = const [],
  }) async {
    if (!_isMobileSupported) return;
    await init();
    if (!_initialized) return;

    await _logDao.pruneOldLogs();

    final subDayCounts = <String, int>{};
    for (final sub in subscriptions) {
      await syncSubscriptionReminders(sub, topicDayCounts: subDayCounts);
    }

    final warrantyDayCounts = <String, int>{};
    for (final txn in transactions) {
      if (txn.warrantyExpiry != null) {
        await syncWarrantyReminder(txn, topicDayCounts: warrantyDayCounts);
      }
    }

    await syncVoucherReminders(vouchers);
  }

  Future<bool> sendTestNotification() async {
    if (!_isMobileSupported) return false;
    final granted = await requestPermissions();
    if (!_initialized) return false;

    await _plugin.show(
      id: 999999,
      title: 'Finzy Reminders Active',
      body:
          'Offline alerts are enabled for vouchers (3 days before, max 2/day/topic), OTTs, EMIs, card bills & budgets.',
      notificationDetails: _notificationDetails(),
      payload: 'test',
    );
    return granted;
  }
}
