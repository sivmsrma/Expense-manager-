import 'package:flutter/material.dart';

class CategoryModel {
  final int? id;
  final String name;
  final String type; // 'expense' | 'income'
  final String iconKey;
  final int colorHex;
  final bool isDefault;

  CategoryModel({
    this.id,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorHex,
    this.isDefault = false,
  });

  Color get color => Color(colorHex);
  IconData get icon => categoryIcons[iconKey] ?? Icons.category_rounded;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'type': type,
        'icon_key': iconKey,
        'color_hex': colorHex,
        'is_default': isDefault ? 1 : 0,
      };

  factory CategoryModel.fromMap(Map<String, dynamic> map) => CategoryModel(
        id: map['id'] as int?,
        name: map['name'] as String,
        type: map['type'] as String,
        iconKey: map['icon_key'] as String,
        colorHex: map['color_hex'] as int,
        isDefault: (map['is_default'] as int? ?? 0) == 1,
      );

  // Release-build safe icon registry (Custom categories ke liye bhi yahi use honge)
  static const Map<String, IconData> categoryIcons = {
    'food': Icons.restaurant_rounded,
    'groceries': Icons.shopping_basket_rounded,
    'travel': Icons.directions_car_rounded,
    'bills': Icons.receipt_long_rounded,
    'shopping': Icons.shopping_bag_rounded,
    'rent': Icons.home_rounded,
    'health': Icons.medical_services_rounded,
    'entertainment': Icons.movie_rounded,
    'education': Icons.school_rounded,
    'salary': Icons.account_balance_wallet_rounded,
    'freelance': Icons.laptop_mac_rounded,
    'business': Icons.storefront_rounded,
    'investment': Icons.trending_up_rounded,
    'bonus': Icons.card_giftcard_rounded,
    'other': Icons.grid_view_rounded,
  };
}