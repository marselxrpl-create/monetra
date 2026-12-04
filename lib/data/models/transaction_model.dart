import '../../core/utils/app_date.dart';
import 'transaction_type.dart';

/// A single income or expense record stored in the `transactions` table.
class TransactionModel {
  const TransactionModel({
    this.id = 0,
    required this.type,
    required this.amount,
    required this.categoryId,
    this.note,
    required this.transactionDate,
    required this.createdAt,
    required this.updatedAt,
    this.categoryName,
    this.categoryIcon,
    this.categoryColor,
  });

  final int id;
  final TransactionType type;

  /// Amount in whole rupiah.
  final int amount;
  final int categoryId;
  final String? note;
  final DateTime transactionDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Filled in by joins so lists do not need a second lookup.
  final String? categoryName;
  final String? categoryIcon;
  final int? categoryColor;

  bool get isIncome => type.isIncome;

  /// Positive for income, negative for expense.
  int get signedAmount => isIncome ? amount : -amount;

  TransactionModel copyWith({
    int? id,
    TransactionType? type,
    int? amount,
    int? categoryId,
    String? note,
    DateTime? transactionDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? categoryName,
    String? categoryIcon,
    int? categoryColor,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      note: note ?? this.note,
      transactionDate: transactionDate ?? this.transactionDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      categoryName: categoryName ?? this.categoryName,
      categoryIcon: categoryIcon ?? this.categoryIcon,
      categoryColor: categoryColor ?? this.categoryColor,
    );
  }

  factory TransactionModel.fromMap(Map<String, Object?> map) {
    final DateTime fallback = DateTime.now();
    return TransactionModel(
      id: (map['id'] as num?)?.toInt() ?? 0,
      type: TransactionType.fromDb(map['type']),
      amount: (map['amount'] as num?)?.toInt() ?? 0,
      categoryId: (map['category_id'] as num?)?.toInt() ?? 0,
      note: map['note'] as String?,
      transactionDate: AppDate.tryParse(map['transaction_date']) ?? fallback,
      createdAt: AppDate.tryParse(map['created_at']) ?? fallback,
      updatedAt: AppDate.tryParse(map['updated_at']) ?? fallback,
      categoryName: map['category_name'] as String?,
      categoryIcon: map['category_icon'] as String?,
      categoryColor: (map['category_color'] as num?)?.toInt(),
    );
  }

  Map<String, Object?> toMap({bool includeId = true}) {
    return <String, Object?>{
      if (includeId && id > 0) 'id': id,
      'type': type.dbValue,
      'amount': amount,
      'category_id': categoryId,
      'note': note,
      'transaction_date': AppDate.key(transactionDate),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  @override
  String toString() =>
      'TransactionModel(id: $id, ${type.dbValue}, $amount, $categoryId)';
}
