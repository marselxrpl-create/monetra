import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/category_icons.dart';
import '../../core/utils/money.dart';
import '../../core/utils/thousands_input_formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../../core/widgets/gradient_button.dart';
import '../../data/models/budget_model.dart';
import '../../data/models/category_model.dart';
import '../../data/models/transaction_type.dart';
import '../../state/finance_provider.dart';

/// Opens the create/edit budget sheet. Returns `true` when saved.
Future<bool?> showBudgetFormSheet(
  BuildContext context, {
  BudgetModel? existing,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => BudgetFormSheet(existing: existing),
  );
}

class BudgetFormSheet extends StatefulWidget {
  const BudgetFormSheet({super.key, this.existing});

  final BudgetModel? existing;

  @override
  State<BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends State<BudgetFormSheet> {
  late final TextEditingController _amount;
  int? _categoryId;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.existing?.categoryId;
    _amount = TextEditingController(
      text: widget.existing == null
          ? ''
          : Money.input(widget.existing!.amountLimit),
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final int? amount = Money.parse(_amount.text);
    if (amount == null) {
      AppSnackBar.warning(context, 'Batas anggaran harus lebih dari Rp0');
      return;
    }
    final int? categoryId = _categoryId;
    if (categoryId == null) {
      AppSnackBar.warning(context, 'Pilih kategori anggaran');
      return;
    }

    setState(() => _saving = true);
    final NavigatorState navigator = Navigator.of(context);
    final FinanceProvider finance = context.read<FinanceProvider>();
    try {
      await finance.saveBudget(
        categoryId: categoryId,
        amountLimit: amount,
        month: finance.period.month,
        year: finance.period.year,
      );
      if (!mounted) return;
      navigator.pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppSnackBar.error(context, 'Gagal menyimpan anggaran: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final FinanceProvider finance = context.watch<FinanceProvider>();
    final Set<int> used = finance.budgets
        .map((BudgetModel budget) => budget.categoryId)
        .toSet();
    final List<CategoryModel> options = finance
        .categoriesOf(TransactionType.expense)
        .where(
          (CategoryModel category) =>
              category.id == widget.existing?.categoryId ||
              !used.contains(category.id),
        )
        .toList(growable: false);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _isEditing ? 'Edit anggaran' : 'Anggaran baru',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              Text(
                'Periode ${finance.periodLabel}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              if (!_isEditing) ...<Widget>[
                Text('Kategori pengeluaran', style: theme.textTheme.titleSmall),
                const SizedBox(height: 10),
                if (options.isEmpty)
                  AppCard(
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Semua kategori pengeluaran sudah punya anggaran '
                            'bulan ini. Edit anggaran yang sudah ada.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: options
                        .map((CategoryModel category) {
                          final bool selected = category.id == _categoryId;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _categoryId = category.id),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 170),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? category.color.withValues(alpha: 0.14)
                                    : theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected
                                      ? category.color
                                      : theme.colorScheme.outline,
                                  width: selected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    CategoryIcons.of(category.icon),
                                    size: 16,
                                    color: selected
                                        ? category.color
                                        : theme.colorScheme.onSurface,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    category.name,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: selected
                                              ? category.color
                                              : theme.colorScheme.onSurface,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        })
                        .toList(growable: false),
                  ),
                const SizedBox(height: 20),
              ],
              if (_isEditing)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        CategoryIcons.of(widget.existing!.categoryIcon ?? ''),
                        size: 18,
                        color: widget.existing!.categoryColor == null
                            ? AppColors.emerald
                            : Color(widget.existing!.categoryColor!),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.existing!.categoryName ?? 'Kategori',
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              TextField(
                controller: _amount,
                keyboardType: TextInputType.number,
                inputFormatters: const <TextInputFormatter>[
                  ThousandsInputFormatter(),
                ],
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
                decoration: InputDecoration(
                  labelText: 'Batas anggaran',
                  prefixText: '${Money.symbol} ',
                  prefixStyle: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.emerald,
                    fontWeight: FontWeight.w800,
                  ),
                  hintText: '0',
                ),
              ),
              const SizedBox(height: 20),
              GradientButton(
                label: _isEditing ? 'Simpan anggaran' : 'Buat anggaran',
                icon: Icons.check_rounded,
                busy: _saving,
                onPressed: _save,
              ),
              const SizedBox(height: 10),
              Text(
                'Peringatan muncul saat pemakaian mencapai 80% dan saat '
                'anggaran terlampaui.',
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
