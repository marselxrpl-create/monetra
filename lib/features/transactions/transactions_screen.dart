import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/app_date.dart';
import '../../core/utils/finance_calculator.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/category_avatar.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/category_model.dart';
import '../../data/models/transaction_model.dart';
import '../../data/models/transaction_type.dart';
import '../../state/finance_provider.dart';
import 'transaction_detail_sheet.dart';
import 'transaction_form_sheet.dart';
import 'widgets/transaction_tile.dart';

/// Full transaction history with search and filters.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final TextEditingController _search = TextEditingController();
  TransactionType? _type;
  int? _categoryId;
  DateTimeRange? _range;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _hasFilters =>
      _type != null ||
      _categoryId != null ||
      _range != null ||
      _query.isNotEmpty;

  void _resetFilters() {
    setState(() {
      _type = null;
      _categoryId = null;
      _range = null;
      _query = '';
      _search.clear();
    });
  }

  Future<void> _pickCategory(FinanceProvider finance) async {
    final int? selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext sheetContext) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.75,
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: <Widget>[
              Text(
                'Filter kategori',
                style: Theme.of(sheetContext).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.clear_all_rounded),
                title: const Text('Semua kategori'),
                onTap: () => Navigator.of(sheetContext).pop(0),
              ),
              for (final CategoryModel category in finance.categories)
                ListTile(
                  leading: CategoryAvatar.of(category, size: 36),
                  title: Text(category.name),
                  subtitle: Text(category.type.label),
                  onTap: () => Navigator.of(sheetContext).pop(category.id),
                ),
            ],
          ),
        );
      },
    );
    if (!mounted || selected == null) return;
    setState(() => _categoryId = selected == 0 ? null : selected);
  }

  Future<void> _pickRange() async {
    final DateTime now = DateTime.now();
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5, 12, 31),
      initialDateRange: _range,
      helpText: 'Pilih rentang tanggal',
    );
    if (picked == null) return;
    setState(() => _range = picked);
  }

  @override
  Widget build(BuildContext context) {
    final FinanceProvider finance = context.watch<FinanceProvider>();
    final ThemeData theme = Theme.of(context);
    final List<TransactionModel> items = finance.search(
      query: _query,
      type: _type,
      categoryId: _categoryId,
      from: _range?.start,
      to: _range?.end,
    );
    final FinanceTotals totals = FinanceCalculator.totals(items);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat transaksi'),
        actions: <Widget>[
          if (_hasFilters)
            IconButton(
              tooltip: 'Reset filter',
              onPressed: _resetFilters,
              icon: const Icon(Icons.filter_alt_off_rounded, size: 20),
            ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onChanged: (String value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Cari catatan atau kategori',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: <Widget>[
                _FilterChip(
                  label: 'Semua',
                  selected: _type == null,
                  onTap: () => setState(() => _type = null),
                ),
                _FilterChip(
                  label: 'Pemasukan',
                  selected: _type == TransactionType.income,
                  color: AppColors.emerald,
                  onTap: () => setState(
                    () => _type = _type == TransactionType.income
                        ? null
                        : TransactionType.income,
                  ),
                ),
                _FilterChip(
                  label: 'Pengeluaran',
                  selected: _type == TransactionType.expense,
                  color: AppColors.danger,
                  onTap: () => setState(
                    () => _type = _type == TransactionType.expense
                        ? null
                        : TransactionType.expense,
                  ),
                ),
                _FilterChip(
                  label: _categoryId == null
                      ? 'Kategori'
                      : finance.categoryById(_categoryId!)?.name ?? 'Kategori',
                  selected: _categoryId != null,
                  onTap: () => _pickCategory(finance),
                ),
                _FilterChip(
                  label: _range == null
                      ? 'Tanggal'
                      : '${AppDate.short(_range!.start)} - '
                            '${AppDate.short(_range!.end)}',
                  selected: _range != null,
                  onTap: _pickRange,
                  onClear: _range == null
                      ? null
                      : () => setState(() => _range = null),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
            child: Row(
              children: <Widget>[
                Text(
                  '${items.length} transaksi',
                  style: theme.textTheme.labelSmall,
                ),
                const Spacer(),
                Text(
                  '+${Money.compact(totals.income)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.emerald,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '-${Money.compact(totals.expense)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'Tidak ada transaksi',
                    message: _hasFilters
                        ? 'Coba ubah kata kunci atau filter yang dipakai.'
                        : 'Transaksi yang kamu catat akan muncul di sini.',
                    actionLabel: _hasFilters
                        ? 'Reset filter'
                        : 'Tambah transaksi',
                    onAction: _hasFilters
                        ? _resetFilters
                        : () => showTransactionFormSheet(context),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 130),
                    itemCount: items.length,
                    itemBuilder: (BuildContext context, int index) {
                      final TransactionModel item = items[index];
                      final bool newDay =
                          index == 0 ||
                          !AppDate.isSameDay(
                            items[index - 1].transactionDate,
                            item.transactionDate,
                          );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (newDay) _DateHeader(date: item.transactionDate),
                          TransactionTile(
                            transaction: item,
                            onTap: () =>
                                showTransactionDetailSheet(context, item),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _DateHeader extends StatelessWidget {
  const _DateHeader({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Row(
        children: <Widget>[
          Text(
            AppDate.relativeLabel(date),
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Divider(
              color: theme.colorScheme.outline.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
    this.onClear,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = color ?? AppColors.emerald;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.only(
            left: 14,
            right: onClear == null ? 14 : 6,
            top: 9,
            bottom: 9,
          ),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.14)
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? accent : theme.colorScheme.outline,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected ? accent : theme.colorScheme.onSurface,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              if (onClear != null)
                GestureDetector(
                  onTap: onClear,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Icon(Icons.close_rounded, size: 15, color: accent),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
