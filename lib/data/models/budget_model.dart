/// A monthly spending limit for one expense category.
class BudgetModel {
  const BudgetModel({
    this.id = 0,
    required this.categoryId,
    required this.amountLimit,
    required this.periodMonth,
    required this.periodYear,
    required this.createdAt,
    this.spent = 0,
    this.categoryName,
    this.categoryIcon,
    this.categoryColor,
  });

  final int id;
  final int categoryId;
  final int amountLimit;
  final int periodMonth;
  final int periodYear;
  final DateTime createdAt;

  /// Computed by the finance layer, never stored.
  final int spent;
  final String? categoryName;
  final String? categoryIcon;
  final int? categoryColor;

  int get remaining => amountLimit - spent;

  bool get isOverBudget => spent > amountLimit;

  bool get isNearLimit =>
      !isOverBudget && amountLimit > 0 && spent / amountLimit >= 0.8;

  /// Progress clamped to 0..1 for progress indicators. May exceed 1 when over.
  double get progress => amountLimit <= 0 ? 0 : spent / amountLimit;

  BudgetModel copyWith({int? spent}) {
    return BudgetModel(
      id: id,
      categoryId: categoryId,
      amountLimit: amountLimit,
      periodMonth: periodMonth,
      periodYear: periodYear,
      createdAt: createdAt,
      spent: spent ?? this.spent,
      categoryName: categoryName,
      categoryIcon: categoryIcon,
      categoryColor: categoryColor,
    );
  }

  factory BudgetModel.fromMap(Map<String, Object?> map) {
    return BudgetModel(
      id: (map['id'] as num?)?.toInt() ?? 0,
      categoryId: (map['category_id'] as num?)?.toInt() ?? 0,
      amountLimit: (map['amount_limit'] as num?)?.toInt() ?? 0,
      periodMonth: (map['period_month'] as num?)?.toInt() ?? 1,
      periodYear: (map['period_year'] as num?)?.toInt() ?? 1970,
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
      spent: (map['spent'] as num?)?.toInt() ?? 0,
      categoryName: map['category_name'] as String?,
      categoryIcon: map['category_icon'] as String?,
      categoryColor: (map['category_color'] as num?)?.toInt(),
    );
  }

  Map<String, Object?> toMap({bool includeId = true}) {
    return <String, Object?>{
      if (includeId && id > 0) 'id': id,
      'category_id': categoryId,
      'amount_limit': amountLimit,
      'period_month': periodMonth,
      'period_year': periodYear,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
