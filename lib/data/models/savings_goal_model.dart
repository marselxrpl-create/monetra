/// A savings target such as "Beli laptop" or "Dana darurat".
class SavingsGoalModel {
  const SavingsGoalModel({
    this.id = 0,
    required this.name,
    required this.targetAmount,
    this.targetDate,
    this.isArchived = false,
    required this.createdAt,
    this.saved = 0,
  });

  final int id;
  final String name;
  final int targetAmount;
  final DateTime? targetDate;
  final bool isArchived;
  final DateTime createdAt;

  /// Total of all contributions, computed by the finance layer.
  final int saved;

  int get remaining => (targetAmount - saved).clamp(0, targetAmount);

  /// 0..1 progress towards the target.
  double get progress =>
      targetAmount <= 0 ? 0 : (saved / targetAmount).clamp(0.0, 1.0);

  bool get isCompleted => saved >= targetAmount;

  /// Days left until [targetDate]; negative when the date has passed.
  int? get daysLeft {
    final DateTime? date = targetDate;
    if (date == null) return null;
    final DateTime now = DateTime.now();
    return DateTime(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
  }

  SavingsGoalModel copyWith({
    int? id,
    String? name,
    int? targetAmount,
    DateTime? targetDate,
    bool? isArchived,
    DateTime? createdAt,
    int? saved,
    bool clearTargetDate = false,
  }) {
    return SavingsGoalModel(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      targetDate: clearTargetDate ? null : (targetDate ?? this.targetDate),
      isArchived: isArchived ?? this.isArchived,
      createdAt: createdAt ?? this.createdAt,
      saved: saved ?? this.saved,
    );
  }

  factory SavingsGoalModel.fromMap(Map<String, Object?> map) {
    return SavingsGoalModel(
      id: (map['id'] as num?)?.toInt() ?? 0,
      name: map['name'] as String? ?? 'Target',
      targetAmount: (map['target_amount'] as num?)?.toInt() ?? 0,
      targetDate: DateTime.tryParse(map['target_date']?.toString() ?? ''),
      isArchived: ((map['is_archived'] as num?)?.toInt() ?? 0) == 1,
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
      saved: (map['saved'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, Object?> toMap({bool includeId = true}) {
    return <String, Object?>{
      if (includeId && id > 0) 'id': id,
      'name': name,
      'target_amount': targetAmount,
      'target_date': targetDate?.toIso8601String(),
      'is_archived': isArchived ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
