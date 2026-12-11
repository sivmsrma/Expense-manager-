import 'package:material_ui/material_ui.dart';

class AccountModel {
  final int? id;
  final String name;
  final String type; // 'bank' | 'cash' | 'card' | 'upi'
  final double initialBalance;
  final int colorHex;
  final String iconKey;
  final bool isDefault;

  const AccountModel({
    this.id,
    required this.name,
    required this.type,
    this.initialBalance = 0,
    required this.colorHex,
    required this.iconKey,
    this.isDefault = false,
  });

  Color get color => Color(colorHex);
  IconData get icon => accountIcons[iconKey] ?? Icons.account_balance_wallet_rounded;

  AccountModel copyWith({
    int? id,
    String? name,
    String? type,
    double? initialBalance,
    int? colorHex,
    String? iconKey,
    bool? isDefault,
  }) {
    return AccountModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      initialBalance: initialBalance ?? this.initialBalance,
      colorHex: colorHex ?? this.colorHex,
      iconKey: iconKey ?? this.iconKey,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'type': type,
        'initial_balance': initialBalance,
        'color_hex': colorHex,
        'icon_key': iconKey,
        'is_default': isDefault ? 1 : 0,
      };

  factory AccountModel.fromMap(Map<String, dynamic> map) => AccountModel(
        id: map['id'] as int?,
        name: map['name'] as String,
        type: map['type'] as String? ?? 'bank',
        initialBalance: (map['initial_balance'] as num?)?.toDouble() ?? 0,
        colorHex: (map['color_hex'] as num).toInt(),
        iconKey: map['icon_key'] as String? ?? 'bank',
        isDefault: (map['is_default'] as int? ?? 0) == 1,
      );

  static const Map<String, IconData> accountIcons = {
    'bank': Icons.account_balance_rounded,
    'cash': Icons.payments_rounded,
    'card': Icons.credit_card_rounded,
    'upi': Icons.qr_code_scanner_rounded,
    'wallet': Icons.account_balance_wallet_rounded,
  };
}
