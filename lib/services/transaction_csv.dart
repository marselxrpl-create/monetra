import 'package:csv/csv.dart';

import '../core/utils/app_date.dart';
import '../data/models/transaction_model.dart';

/// Builds the CSV export once so every platform writes identical content.
/// Includes a BOM so Excel reads accents correctly.
String transactionsCsv(List<TransactionModel> transactions) {
  final List<TransactionModel> sorted = List<TransactionModel>.from(transactions)
    ..sort((TransactionModel a, TransactionModel b) {
      final int byDate = a.transactionDate.compareTo(b.transactionDate);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });

  final List<List<dynamic>> rows = <List<dynamic>>[
    <dynamic>[
      'Tanggal',
      'Jenis',
      'Kategori',
      'Catatan',
      'Nominal (Rp)',
      'Dibuat',
    ],
    for (final TransactionModel item in sorted)
      <dynamic>[
        AppDate.key(item.transactionDate),
        item.type.label,
        item.categoryName ?? '',
        item.note ?? '',
        item.amount,
        item.createdAt.toIso8601String(),
      ],
  ];

  return const CsvEncoder(addBom: true).convert(rows);
}
