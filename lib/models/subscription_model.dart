import 'package:material_ui/material_ui.dart';

class SubscriptionPreset {
  final String key;
  final String name;
  final int colorHex;
  final double defaultAmount;
  final String defaultCycle;
  final String defaultKind;

  const SubscriptionPreset({
    required this.key,
    required this.name,
    required this.colorHex,
    required this.defaultAmount,
    required this.defaultCycle,
    this.defaultKind = 'subscription',
  });
}

class SubscriptionModel {
  final int? id;
  final String name;
  final String serviceKey;
  final String entryKind; // 'subscription' | 'emi' | 'card_bill'
  final int colorHex;
  final double amount;
  final String billingCycle; // 'monthly' | 'quarterly' | 'yearly' | 'custom'
  final DateTime startDate;
  final DateTime expiryDate;
  final int remindDaysBefore; // -1 = Off, 0 = Expiry day, 1/3/7 = days before
  final bool autoRenew;
  final String paymentMode;
  final String status; // 'active' | 'paused' | 'cancelled'
  final String? note;

  const SubscriptionModel({
    this.id,
    required this.name,
    required this.serviceKey,
    this.entryKind = 'subscription',
    required this.colorHex,
    required this.amount,
    required this.billingCycle,
    required this.startDate,
    required this.expiryDate,
    this.remindDaysBefore = 3,
    this.autoRenew = true,
    this.paymentMode = 'UPI',
    this.status = 'active',
    this.note,
  });

  Color get color => Color(colorHex);
  IconData get icon => serviceIcons[serviceKey] ?? Icons.subscriptions_rounded;
  bool get isActive => status == 'active';

  String get entryKindLabel {
    switch (entryKind) {
      case 'emi':
        return 'EMI';
      case 'card_bill':
        return 'Card Bill';
      default:
        return 'OTT / Sub';
    }
  }

  String get billingCycleLabel {
    switch (billingCycle) {
      case 'monthly':
        return 'Monthly';
      case 'quarterly':
        return 'Quarterly';
      case 'yearly':
        return 'Yearly';
      default:
        return 'Custom';
    }
  }

  double get monthlyEquivalent {
    switch (billingCycle) {
      case 'quarterly':
        return amount / 3;
      case 'yearly':
        return amount / 12;
      default:
        return amount;
    }
  }

  int daysRemaining({DateTime? from}) {
    final base = from ?? DateTime.now();
    final today = DateTime(base.year, base.month, base.day);
    final expiry = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return expiry.difference(today).inDays;
  }

  bool isExpiringSoon({DateTime? from}) =>
      isActive && daysRemaining(from: from) <= 7;

  DateTime computeNextExpiryDate() {
    switch (billingCycle) {
      case 'yearly':
        return _addMonthsClamped(expiryDate, 12);
      case 'quarterly':
        return _addMonthsClamped(expiryDate, 3);
      case 'monthly':
      default:
        return _addMonthsClamped(expiryDate, 1);
    }
  }

  static DateTime _addMonthsClamped(DateTime date, int monthsToAdd) {
    final totalMonths = (date.year * 12 + (date.month - 1)) + monthsToAdd;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final maxDay = DateTime(targetYear, targetMonth + 1, 0).day;
    final targetDay = date.day > maxDay ? maxDay : date.day;
    return DateTime(targetYear, targetMonth, targetDay);
  }

  SubscriptionModel copyWith({
    int? id,
    String? name,
    String? serviceKey,
    String? entryKind,
    int? colorHex,
    double? amount,
    String? billingCycle,
    DateTime? startDate,
    DateTime? expiryDate,
    int? remindDaysBefore,
    bool? autoRenew,
    String? paymentMode,
    String? status,
    String? note,
  }) {
    return SubscriptionModel(
      id: id ?? this.id,
      name: name ?? this.name,
      serviceKey: serviceKey ?? this.serviceKey,
      entryKind: entryKind ?? this.entryKind,
      colorHex: colorHex ?? this.colorHex,
      amount: amount ?? this.amount,
      billingCycle: billingCycle ?? this.billingCycle,
      startDate: startDate ?? this.startDate,
      expiryDate: expiryDate ?? this.expiryDate,
      remindDaysBefore: remindDaysBefore ?? this.remindDaysBefore,
      autoRenew: autoRenew ?? this.autoRenew,
      paymentMode: paymentMode ?? this.paymentMode,
      status: status ?? this.status,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'service_key': serviceKey,
        'entry_kind': entryKind,
        'color_hex': colorHex,
        'amount': amount,
        'billing_cycle': billingCycle,
        'start_date': startDate.toIso8601String(),
        'expiry_date': expiryDate.toIso8601String(),
        'remind_days_before': remindDaysBefore,
        'auto_renew': autoRenew ? 1 : 0,
        'payment_mode': paymentMode,
        'status': status,
        'note': note,
      };

  factory SubscriptionModel.fromMap(Map<String, dynamic> map) =>
      SubscriptionModel(
        id: map['id'] as int?,
        name: map['name'] as String,
        serviceKey: map['service_key'] as String? ?? 'custom',
        entryKind: map['entry_kind'] as String? ?? 'subscription',
        colorHex: (map['color_hex'] as num).toInt(),
        amount: (map['amount'] as num).toDouble(),
        billingCycle: map['billing_cycle'] as String? ?? 'monthly',
        startDate: DateTime.parse(map['start_date'] as String),
        expiryDate: DateTime.parse(map['expiry_date'] as String),
        remindDaysBefore: (map['remind_days_before'] as num?)?.toInt() ?? 3,
        autoRenew: (map['auto_renew'] as int? ?? 1) == 1,
        paymentMode: map['payment_mode'] as String? ?? 'UPI',
        status: map['status'] as String? ?? 'active',
        note: map['note'] as String?,
      );

  static const Map<String, IconData> serviceIcons = {
    'netflix': Icons.movie_filter_rounded,
    'prime': Icons.play_circle_rounded,
    'hotstar': Icons.star_rounded,
    'spotify': Icons.music_note_rounded,
    'youtube': Icons.smart_display_rounded,
    'sonyliv': Icons.live_tv_rounded,
    'zee5': Icons.tv_rounded,
    'icloud': Icons.cloud_rounded,
    'gym': Icons.fitness_center_rounded,
    'card_bill': Icons.credit_card_rounded,
    'emi': Icons.account_balance_rounded,
    'custom': Icons.subscriptions_rounded,
  };

  static const List<SubscriptionPreset> presets = [
    SubscriptionPreset(
      key: 'netflix',
      name: 'Netflix',
      colorHex: 0xFFE50914,
      defaultAmount: 649,
      defaultCycle: 'monthly',
    ),
    SubscriptionPreset(
      key: 'prime',
      name: 'Prime Video',
      colorHex: 0xFF00A8E1,
      defaultAmount: 1499,
      defaultCycle: 'yearly',
    ),
    SubscriptionPreset(
      key: 'hotstar',
      name: 'JioHotstar',
      colorHex: 0xFF1F80E0,
      defaultAmount: 299,
      defaultCycle: 'quarterly',
    ),
    SubscriptionPreset(
      key: 'spotify',
      name: 'Spotify',
      colorHex: 0xFF1DB954,
      defaultAmount: 119,
      defaultCycle: 'monthly',
    ),
    SubscriptionPreset(
      key: 'youtube',
      name: 'YouTube Premium',
      colorHex: 0xFFFF0000,
      defaultAmount: 149,
      defaultCycle: 'monthly',
    ),
    SubscriptionPreset(
      key: 'card_bill',
      name: 'Credit Card Bill',
      colorHex: 0xFF7E57C2,
      defaultAmount: 5000,
      defaultCycle: 'monthly',
      defaultKind: 'card_bill',
    ),
    SubscriptionPreset(
      key: 'emi',
      name: 'Monthly EMI',
      colorHex: 0xFF42A5F5,
      defaultAmount: 3500,
      defaultCycle: 'monthly',
      defaultKind: 'emi',
    ),
    SubscriptionPreset(
      key: 'icloud',
      name: 'iCloud+',
      colorHex: 0xFF42A5F5,
      defaultAmount: 75,
      defaultCycle: 'monthly',
    ),
    SubscriptionPreset(
      key: 'gym',
      name: 'Gym / Fitness',
      colorHex: 0xFF26A69A,
      defaultAmount: 1500,
      defaultCycle: 'monthly',
    ),
    SubscriptionPreset(
      key: 'custom',
      name: 'Custom',
      colorHex: 0xFFFF6B6B,
      defaultAmount: 199,
      defaultCycle: 'monthly',
    ),
  ];
}
