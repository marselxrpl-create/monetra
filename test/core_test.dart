import 'package:flutter_test/flutter_test.dart';
import 'package:monetra/core/utils/app_date.dart';
import 'package:monetra/core/utils/finance_calculator.dart';
import 'package:monetra/core/utils/money.dart';
import 'package:monetra/data/models/budget_model.dart';
import 'package:monetra/data/models/transaction_model.dart';
import 'package:monetra/data/models/transaction_type.dart';
import 'package:monetra/services/pin_service.dart';

TransactionModel _tx({
  int id = 1,
  TransactionType type = TransactionType.expense,
  int amount = 1000,
  int categoryId = 1,
  DateTime? date,
  String? note,
}) {
  final DateTime when = date ?? DateTime(2026, 10, 15);
  return TransactionModel(
    id: id,
    type: type,
    amount: amount,
    categoryId: categoryId,
    note: note,
    transactionDate: when,
    createdAt: when,
    updatedAt: when,
  );
}

void main() {
  group('Money formatting', () {
    test('uses Indonesian thousand separators', () {
      expect(Money.format(150000, withSymbol: 'Rp'), 'Rp150.000');
      expect(Money.format(1234, withSymbol: 'Rp'), 'Rp1.234');
      expect(Money.format(1000000, withSymbol: 'Rp'), 'Rp1.000.000');
      expect(Money.format(0, withSymbol: 'Rp'), 'Rp0');
      expect(Money.format(-50000, withSymbol: 'Rp'), '-Rp50.000');
    });

    test('supports alternative symbols', () {
      expect(Money.format(150000, withSymbol: 'IDR '), 'IDR 150.000');
      expect(Money.format(150000, withSymbol: ''), '150.000');
    });

    test('parses raw user input into rupiah', () {
      expect(Money.parse('Rp 150.000'), 150000);
      expect(Money.parse('150000'), 150000);
      expect(Money.parse('1.250.000'), 1250000);
    });

    test('rejects empty, zero and non numeric input', () {
      expect(Money.parse(''), isNull);
      expect(Money.parse('0'), isNull);
      expect(Money.parse('abc'), isNull);
    });

    test('compacts large amounts for charts', () {
      expect(Money.compact(1500), contains('rb'));
      expect(Money.compact(1250000), contains('jt'));
      expect(Money.compact(2500000000), contains('M'));
    });
  });

  group('AppDate', () {
    test('builds and parses storage keys', () {
      expect(AppDate.key(DateTime(2026, 1, 5)), '2026-01-05');
      final DateTime parsed = AppDate.parseKey('2026-01-05');
      expect(parsed.year, 2026);
      expect(parsed.month, 1);
      expect(parsed.day, 5);
    });

    test('formats Indonesian labels', () {
      final DateTime date = DateTime(2026, 10, 30);
      expect(AppDate.short(date), '30 Okt 2026');
      expect(AppDate.long(date), 'Jumat, 30 Oktober 2026');
      expect(AppDate.monthYear(date), 'Oktober 2026');
      expect(AppDate.format(date, pattern: 0), '30/10/2026');
      expect(AppDate.format(date, pattern: 2), '2026-10-30');
    });

    test('labels today and yesterday', () {
      final DateTime now = DateTime(2026, 10, 30, 9);
      expect(
        AppDate.relativeLabel(DateTime(2026, 10, 30), now: now),
        'Hari ini',
      );
      expect(
        AppDate.relativeLabel(DateTime(2026, 10, 29), now: now),
        'Kemarin',
      );
      expect(
        AppDate.relativeLabel(DateTime(2026, 10, 20), now: now),
        '20 Okt 2026',
      );
    });

    test('handles month arithmetic and month lengths', () {
      expect(
        AppDate.addMonths(DateTime(2026, 1, 31), 1),
        DateTime(2026, 2, 28),
      );
      expect(
        AppDate.addMonths(DateTime(2026, 1, 15), -1),
        DateTime(2025, 12, 15),
      );
      expect(
        AppDate.addMonths(DateTime(2026, 12, 10), 1),
        DateTime(2027, 1, 10),
      );
      expect(AppDate.daysInMonth(2026, 2), 28);
      expect(AppDate.daysInMonth(2024, 2), 29);
    });
  });

  group('FinanceCalculator', () {
    test('separates income and expense totals', () {
      final List<TransactionModel> data = <TransactionModel>[
        _tx(id: 1, type: TransactionType.income, amount: 5000000),
        _tx(id: 2, type: TransactionType.expense, amount: 250000),
        _tx(id: 3, type: TransactionType.expense, amount: 150000),
      ];
      final FinanceTotals totals = FinanceCalculator.totals(data);
      expect(totals.income, 5000000);
      expect(totals.expense, 400000);
      expect(totals.balance, 4600000);
      expect(FinanceCalculator.balance(data), 4600000);
    });

    test('filters totals by year and month', () {
      final List<TransactionModel> data = <TransactionModel>[
        _tx(
          id: 1,
          type: TransactionType.income,
          amount: 100,
          date: DateTime(2026, 9, 1),
        ),
        _tx(
          id: 2,
          type: TransactionType.income,
          amount: 200,
          date: DateTime(2026, 10, 1),
        ),
        _tx(
          id: 3,
          type: TransactionType.expense,
          amount: 50,
          date: DateTime(2025, 10, 1),
        ),
      ];
      final FinanceTotals october = FinanceCalculator.totals(
        data,
        year: 2026,
        month: 10,
      );
      expect(october.income, 200);
      expect(october.expense, 0);
    });

    test('groups expense per category', () {
      final List<TransactionModel> data = <TransactionModel>[
        _tx(id: 1, amount: 10000, categoryId: 7),
        _tx(id: 2, amount: 5000, categoryId: 7),
        _tx(id: 3, amount: 20000, categoryId: 8),
        _tx(id: 4, type: TransactionType.income, amount: 99999, categoryId: 7),
      ];
      final Map<int, int> result = FinanceCalculator.expenseByCategory(
        data,
        year: 2026,
        month: 10,
      );
      expect(result[7], 15000);
      expect(result[8], 20000);
      expect(result.length, 2);
    });

    test('applies spending to budgets', () {
      final List<TransactionModel> data = <TransactionModel>[
        _tx(id: 1, amount: 80000, categoryId: 3),
        _tx(id: 2, amount: 40000, categoryId: 3),
      ];
      final BudgetModel budget = BudgetModel(
        id: 1,
        categoryId: 3,
        amountLimit: 100000,
        periodMonth: 10,
        periodYear: 2026,
        createdAt: DateTime(2026, 10, 1),
      );
      final List<BudgetModel> applied = FinanceCalculator.applySpending(
        <BudgetModel>[budget],
        data,
      );
      expect(applied.single.spent, 120000);
      expect(applied.single.isOverBudget, isTrue);
      expect(applied.single.remaining, -20000);
    });

    test('builds monthly cash flow labels', () {
      final List<ChartPoint> points = FinanceCalculator.monthlyCashFlow(
        <TransactionModel>[
          _tx(
            id: 1,
            type: TransactionType.income,
            amount: 900,
            date: DateTime(2026, 8, 3),
          ),
        ],
        months: 3,
        anchor: DateTime(2026, 10, 15),
      );
      expect(points.length, 3);
      expect(points.map((ChartPoint p) => p.label).toList(), <String>[
        'Agu',
        'Sep',
        'Okt',
      ]);
      expect(points.first.income, 900);
    });

    test('searches notes, categories and amounts', () {
      final List<TransactionModel> data = <TransactionModel>[
        TransactionModel(
          id: 1,
          type: TransactionType.expense,
          amount: 45000,
          categoryId: 1,
          note: 'Makan siang',
          transactionDate: DateTime(2026, 10, 20),
          createdAt: DateTime(2026, 10, 20),
          updatedAt: DateTime(2026, 10, 20),
          categoryName: 'Makanan',
        ),
        _tx(id: 2, amount: 3000, date: DateTime(2026, 10, 25), note: 'Parkir'),
      ];
      expect(FinanceCalculator.filter(data, query: 'makan').length, 1);
      expect(FinanceCalculator.filter(data, query: '45.000').length, 1);
      expect(
        FinanceCalculator.filter(
          data,
          type: TransactionType.expense,
          from: DateTime(2026, 10, 22),
        ).single.id,
        2,
      );
      expect(
        FinanceCalculator.filter(data, categoryName: 'Makanan').single.id,
        1,
      );
    });

    test('daily cash flow covers requested window', () {
      final List<ChartPoint> points = FinanceCalculator.dailyCashFlow(
        <TransactionModel>[
          _tx(
            id: 1,
            type: TransactionType.income,
            amount: 700,
            date: DateTime(2026, 10, 30),
          ),
        ],
        days: 7,
        anchor: DateTime(2026, 10, 30),
      );
      expect(points.length, 7);
      expect(points.last.label, '30');
      expect(points.last.income, 700);
    });
  });

  group('BudgetModel', () {
    test('reports progress and warning thresholds', () {
      final BudgetModel safe = BudgetModel(
        categoryId: 1,
        amountLimit: 100000,
        periodMonth: 10,
        periodYear: 2026,
        createdAt: DateTime(2026, 10, 1),
        spent: 79000,
      );
      final BudgetModel near = BudgetModel(
        categoryId: 1,
        amountLimit: 100000,
        periodMonth: 10,
        periodYear: 2026,
        createdAt: DateTime(2026, 10, 1),
        spent: 80000,
      );
      expect(safe.isNearLimit, isFalse);
      expect(near.isNearLimit, isTrue);
      expect(near.isOverBudget, isFalse);
      expect(near.progress, closeTo(0.8, 0.0001));
    });
  });

  group('PinService', () {
    test('hashes deterministically and verifies', () {
      final String hash = PinService.hash('1234');
      expect(hash, PinService.hash('1234'));
      expect(hash == PinService.hash('4321'), isFalse);
      expect(PinService.matches('1234', hash), isTrue);
      expect(PinService.matches('4321', hash), isFalse);
    });

    test('validates PIN format', () {
      expect(PinService.isValid('1234'), isTrue);
      expect(PinService.isValid('123456'), isTrue);
      expect(PinService.isValid('123'), isFalse);
      expect(PinService.isValid('1234567'), isFalse);
      expect(PinService.isValid('12ab'), isFalse);
    });
  });
}
