class BudgetModel {
  final int? id;
  final int categoryId;
  final double monthlyLimit;
  final int alertAtPercent;

  const BudgetModel({
    this.id,
    required this.categoryId,
    required this.monthlyLimit,
    this.alertAtPercent = 80,
  });

  BudgetModel copyWith({
    int? id,
    int? categoryId,
    double? monthlyLimit,
    int? alertAtPercent,
  }) {
    return BudgetModel(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      monthlyLimit: monthlyLimit ?? this.monthlyLimit,
      alertAtPercent: alertAtPercent ?? this.alertAtPercent,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'category_id': categoryId,
        'monthly_limit': monthlyLimit,
        'alert_at_percent': alertAtPercent,
      };

  factory BudgetModel.fromMap(Map<String, dynamic> map) => BudgetModel(
        id: map['id'] as int?,
        categoryId: (map['category_id'] as num).toInt(),
        monthlyLimit: (map['monthly_limit'] as num).toDouble(),
        alertAtPercent: (map['alert_at_percent'] as num?)?.toInt() ?? 80,
      );
}
