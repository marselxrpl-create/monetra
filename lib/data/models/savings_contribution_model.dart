/// Money set aside towards one [SavingsGoalModel].
class SavingsContributionModel {
  const SavingsContributionModel({
    this.id = 0,
    required this.goalId,
    required this.amount,
    required this.contributionDate,
    this.note,
  });

  final int id;
  final int goalId;
  final int amount;
  final DateTime contributionDate;
  final String? note;

  factory SavingsContributionModel.fromMap(Map<String, Object?> map) {
    return SavingsContributionModel(
      id: (map['id'] as num?)?.toInt() ?? 0,
      goalId: (map['goal_id'] as num?)?.toInt() ?? 0,
      amount: (map['amount'] as num?)?.toInt() ?? 0,
      contributionDate:
          DateTime.tryParse(map['contribution_date']?.toString() ?? '') ??
          DateTime.now(),
      note: map['note'] as String?,
    );
  }

  Map<String, Object?> toMap({bool includeId = true}) {
    return <String, Object?>{
      if (includeId && id > 0) 'id': id,
      'goal_id': goalId,
      'amount': amount,
      'contribution_date': contributionDate.toIso8601String(),
      'note': note,
    };
  }
}
