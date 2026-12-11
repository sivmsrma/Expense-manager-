import 'package:material_ui/material_ui.dart';

class VoucherModel {
  final int? id;
  final String title;
  final String brand;
  final String? code;
  final double? valueAmount;
  final String? discountLabel;
  final String category; // Gift Card | Food | Shopping | Travel | Entertainment | Other
  final DateTime expiryDate;
  final String status; // 'active' | 'redeemed' | 'expired'
  final int remindDaysBefore; // Defaults to 3 days before expiry
  final int colorHex;
  final String? note;
  final DateTime createdAt;

  VoucherModel({
    this.id,
    required this.title,
    required this.brand,
    this.code,
    this.valueAmount,
    this.discountLabel,
    this.category = 'Gift Card',
    required this.expiryDate,
    this.status = 'active',
    this.remindDaysBefore = 3,
    required this.colorHex,
    this.note,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Color get color => Color(colorHex);

  bool get isActive => status == 'active';
  bool get isRedeemed => status == 'redeemed';

  int daysUntilExpiry([DateTime? reference]) {
    final now = reference ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return expiry.difference(today).inDays;
  }

  bool isExpired([DateTime? reference]) {
    if (status == 'expired') return true;
    return status == 'active' && daysUntilExpiry(reference) < 0;
  }

  bool isExpiringSoon({int withinDays = 3, DateTime? reference}) {
    if (!isActive) return false;
    final days = daysUntilExpiry(reference);
    return days >= 0 && days <= withinDays;
  }

  String get effectiveStatus {
    if (status == 'redeemed') return 'redeemed';
    if (status == 'expired' || daysUntilExpiry() < 0) return 'expired';
    return 'active';
  }

  String get benefitSummary {
    if (discountLabel != null && discountLabel!.trim().isNotEmpty) {
      return discountLabel!.trim();
    }
    if (valueAmount != null && valueAmount! > 0) {
      final whole = valueAmount! == valueAmount!.truncateToDouble();
      return '₹${whole ? valueAmount!.toStringAsFixed(0) : valueAmount!.toStringAsFixed(2)} Value';
    }
    return category;
  }

  VoucherModel copyWith({
    int? id,
    String? title,
    String? brand,
    String? code,
    bool clearCode = false,
    double? valueAmount,
    bool clearValueAmount = false,
    String? discountLabel,
    bool clearDiscountLabel = false,
    String? category,
    DateTime? expiryDate,
    String? status,
    int? remindDaysBefore,
    int? colorHex,
    String? note,
    bool clearNote = false,
    DateTime? createdAt,
  }) {
    return VoucherModel(
      id: id ?? this.id,
      title: title ?? this.title,
      brand: brand ?? this.brand,
      code: clearCode ? null : (code ?? this.code),
      valueAmount:
          clearValueAmount ? null : (valueAmount ?? this.valueAmount),
      discountLabel:
          clearDiscountLabel ? null : (discountLabel ?? this.discountLabel),
      category: category ?? this.category,
      expiryDate: expiryDate ?? this.expiryDate,
      status: status ?? this.status,
      remindDaysBefore: remindDaysBefore ?? this.remindDaysBefore,
      colorHex: colorHex ?? this.colorHex,
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'brand': brand,
        'code': code,
        'value_amount': valueAmount,
        'discount_label': discountLabel,
        'category': category,
        'expiry_date': expiryDate.toIso8601String(),
        'status': status,
        'remind_days_before': remindDaysBefore,
        'color_hex': colorHex,
        'note': note,
        'created_at': createdAt.toIso8601String(),
      };

  factory VoucherModel.fromMap(Map<String, dynamic> map) => VoucherModel(
        id: map['id'] as int?,
        title: map['title'] as String,
        brand: map['brand'] as String? ?? 'Brand',
        code: map['code'] as String?,
        valueAmount: (map['value_amount'] as num?)?.toDouble(),
        discountLabel: map['discount_label'] as String?,
        category: map['category'] as String? ?? 'Gift Card',
        expiryDate: DateTime.parse(map['expiry_date'] as String),
        status: map['status'] as String? ?? 'active',
        remindDaysBefore: (map['remind_days_before'] as num?)?.toInt() ?? 3,
        colorHex: (map['color_hex'] as num).toInt(),
        note: map['note'] as String?,
        createdAt: map['created_at'] != null
            ? DateTime.parse(map['created_at'] as String)
            : DateTime.now(),
      );

  static const List<String> voucherCategories = [
    'Gift Card',
    'Food',
    'Shopping',
    'Travel',
    'Entertainment',
    'Other',
  ];

  static const List<int> colorPalette = [
    0xFFFF6B6B,
    0xFF9B51E0,
    0xFF2ECC71,
    0xFF42A5F5,
    0xFFFFA726,
    0xFFEC407A,
    0xFF26A69A,
    0xFF5C6BC0,
  ];
}
