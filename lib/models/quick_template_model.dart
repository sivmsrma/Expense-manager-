import 'package:material_ui/material_ui.dart';

import 'category_model.dart';

class QuickTemplateModel {
  final int? id;
  final String title;
  final double amount;
  final String type; // 'expense' | 'income'
  final int? categoryId;
  final String paymentMode;
  final int? accountId;
  final String iconKey;
  final int colorHex;

  const QuickTemplateModel({
    this.id,
    required this.title,
    required this.amount,
    this.type = 'expense',
    this.categoryId,
    this.paymentMode = 'UPI',
    this.accountId,
    this.iconKey = 'coffee',
    this.colorHex = 0xFFFF6B6B,
  });

  Color get color => Color(colorHex);
  IconData get icon =>
      CategoryModel.categoryIcons[iconKey] ?? Icons.flash_on_rounded;

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'type': type,
        'category_id': categoryId,
        'payment_mode': paymentMode,
        'account_id': accountId,
        'icon_key': iconKey,
        'color_hex': colorHex,
      };

  factory QuickTemplateModel.fromMap(Map<String, dynamic> map) =>
      QuickTemplateModel(
        id: map['id'] as int?,
        title: map['title'] as String,
        amount: (map['amount'] as num).toDouble(),
        type: map['type'] as String? ?? 'expense',
        categoryId: map['category_id'] as int?,
        paymentMode: map['payment_mode'] as String? ?? 'UPI',
        accountId: map['account_id'] as int?,
        iconKey: map['icon_key'] as String? ?? 'coffee',
        colorHex: (map['color_hex'] as num?)?.toInt() ?? 0xFFFF6B6B,
      );
}
