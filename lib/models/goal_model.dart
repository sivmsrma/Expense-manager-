import 'package:material_ui/material_ui.dart';

class GoalModel {
  final int? id;
  final String name;
  final double targetAmount;
  final double savedAmount;
  final DateTime? targetDate;
  final int colorHex;
  final String iconKey;
  final String status; // 'active' | 'completed'

  const GoalModel({
    this.id,
    required this.name,
    required this.targetAmount,
    this.savedAmount = 0,
    this.targetDate,
    required this.colorHex,
    this.iconKey = 'savings',
    this.status = 'active',
  });

  Color get color => Color(colorHex);
  IconData get icon => goalIcons[iconKey] ?? Icons.savings_rounded;
  double get progress =>
      targetAmount <= 0 ? 0 : (savedAmount / targetAmount).clamp(0.0, 1.0);
  bool get isCompleted => status == 'completed' || savedAmount >= targetAmount;

  GoalModel copyWith({
    int? id,
    String? name,
    double? targetAmount,
    double? savedAmount,
    DateTime? targetDate,
    bool clearTargetDate = false,
    int? colorHex,
    String? iconKey,
    String? status,
  }) {
    return GoalModel(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      targetDate: clearTargetDate ? null : (targetDate ?? this.targetDate),
      colorHex: colorHex ?? this.colorHex,
      iconKey: iconKey ?? this.iconKey,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'target_amount': targetAmount,
        'saved_amount': savedAmount,
        'target_date': targetDate?.toIso8601String(),
        'color_hex': colorHex,
        'icon_key': iconKey,
        'status': status,
      };

  factory GoalModel.fromMap(Map<String, dynamic> map) => GoalModel(
        id: map['id'] as int?,
        name: map['name'] as String,
        targetAmount: (map['target_amount'] as num).toDouble(),
        savedAmount: (map['saved_amount'] as num?)?.toDouble() ?? 0,
        targetDate: map['target_date'] != null
            ? DateTime.parse(map['target_date'] as String)
            : null,
        colorHex: (map['color_hex'] as num).toInt(),
        iconKey: map['icon_key'] as String? ?? 'savings',
        status: map['status'] as String? ?? 'active',
      );

  static const Map<String, IconData> goalIcons = {
    'savings': Icons.savings_rounded,
    'phone': Icons.smartphone_rounded,
    'trip': Icons.flight_takeoff_rounded,
    'emergency': Icons.shield_rounded,
    'home': Icons.home_rounded,
    'car': Icons.directions_car_rounded,
    'education': Icons.school_rounded,
    'gift': Icons.card_giftcard_rounded,
  };
}
