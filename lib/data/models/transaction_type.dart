import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// Whether a transaction adds to or subtracts from the balance.
enum TransactionType {
  income('income', 'Pemasukan'),
  expense('expense', 'Pengeluaran');

  const TransactionType(this.dbValue, this.label);

  /// Value stored in SQLite.
  final String dbValue;

  /// Indonesian label shown in the UI.
  final String label;

  static TransactionType fromDb(Object? value) =>
      value == 'income' ? TransactionType.income : TransactionType.expense;

  bool get isIncome => this == TransactionType.income;

  Color get color => isIncome ? AppColors.emerald : AppColors.danger;

  IconData get icon =>
      isIncome ? Icons.south_west_rounded : Icons.north_east_rounded;
}
