import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/category_icons.dart';
import '../../core/utils/app_date.dart';
import '../../core/utils/money.dart';
import '../../core/utils/thousands_input_formatter.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../../core/widgets/gradient_button.dart';
import '../../data/models/category_model.dart';
import '../../data/models/transaction_model.dart';
import '../../data/models/transaction_type.dart';
import '../../state/finance_provider.dart';

/// Opens the add/edit transaction sheet. Returns `true` when data was saved.
Future<bool?> showTransactionFormSheet(
  BuildContext context, {
  TransactionType? initialType,
  TransactionModel? existing,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        TransactionFormSheet(initialType: initialType, existing: existing),
  );
}

class TransactionFormSheet extends StatefulWidget {
  const TransactionFormSheet({super.key, this.initialType, this.existing});

  final TransactionType? initialType;
  final TransactionModel? existing;

  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late TransactionType _type;
  late DateTime _date;
  int? _categoryId;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final TransactionModel? existing = widget.existing;
    _type = existing?.type ?? widget.initialType ?? TransactionType.expense;
    _categoryId = existing?.categoryId;
    _date = existing?.transactionDate ?? AppDate.today();
    _amountController = TextEditingController(
      text: existing == null ? '' : Money.input(existing.amount),
    );
    _noteController = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: 'Pilih tanggal transaksi',
    );
    if (picked == null) return;
    setState(() => _date = AppDate.dateOnly(picked));
  }

  Future<void> _save() async {
    final int? amount = Money.parse(_amountController.text);
    if (amount == null) {
      AppSnackBar.warning(context, 'Nominal harus lebih dari Rp0');
      return;
    }
    final int? categoryId = _categoryId;
    if (categoryId == null) {
      AppSnackBar.warning(context, 'Pilih kategori terlebih dahulu');
      return;
    }

    setState(() => _saving = true);
    final NavigatorState navigator = Navigator.of(context);
    final FinanceProvider finance = context.read<FinanceProvider>();
    final String note = _noteController.text.trim();

    try {
      if (_isEditing) {
        await finance.updateTransaction(
          widget.existing!.copyWith(
            type: _type,
            amount: amount,
            categoryId: categoryId,
            note: note.isEmpty ? null : note,
            transactionDate: _date,
          ),
        );
      } else {
        await finance.createTransaction(
          type: _type,
          amount: amount,
          categoryId: categoryId,
          date: _date,
          note: note,
        );
      }
      if (!mounted) return;
      navigator.pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppSnackBar.error(context, 'Gagal menyimpan: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final FinanceProvider finance = context.watch<FinanceProvider>();
    final List<CategoryModel> categories = finance.categoriesOf(_type);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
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
                      _isEditing ? 'Edit transaksi' : 'Transaksi baru',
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
              const SizedBox(height: 12),
              _TypeSelector(
                value: _type,
                onChanged: (TransactionType value) {
                  setState(() {
                    _type = value;
                    _categoryId = null;
                  });
                },
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _amountController,
                autofocus: false,
                keyboardType: TextInputType.number,
                inputFormatters: const <TextInputFormatter>[
                  ThousandsInputFormatter(),
                ],
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
                decoration: InputDecoration(
                  labelText: 'Nominal',
                  prefixText: '${Money.symbol} ',
                  prefixStyle: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.emerald,
                  ),
                  hintText: '0',
                ),
              ),
              const SizedBox(height: 20),
              Text('Kategori', style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: categories
                    .map((CategoryModel category) {
                      final bool selected = category.id == _categoryId;
                      return _CategoryChip(
                        category: category,
                        selected: selected,
                        onTap: () => setState(() => _categoryId = category.id),
                      );
                    })
                    .toList(growable: false),
              ),
              const SizedBox(height: 20),
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Tanggal',
                    prefixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                  ),
                  child: Text(
                    AppDate.long(_date),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _noteController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  prefixIcon: Icon(Icons.edit_note_rounded),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              GradientButton(
                label: _isEditing ? 'Simpan perubahan' : 'Simpan transaksi',
                icon: Icons.check_rounded,
                busy: _saving,
                onPressed: _save,
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Data langsung tersimpan di SQLite perangkat ini.',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeSelector extends StatelessWidget {
  const _TypeSelector({required this.value, required this.onChanged});

  final TransactionType value;
  final ValueChanged<TransactionType> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      children: TransactionType.values
          .map((TransactionType type) {
            final bool selected = type == value;
            final Color accent = type.color;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: type == TransactionType.income ? 8 : 0,
                ),
                child: GestureDetector(
                  onTap: () => onChanged(type),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: selected
                          ? accent.withValues(alpha: 0.14)
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected ? accent : theme.colorScheme.outline,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(type.icon, size: 18, color: accent),
                        const SizedBox(width: 8),
                        Text(
                          type.label,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: selected
                                ? accent
                                : theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          })
          .toList(growable: false),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final CategoryModel category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? category.color.withValues(alpha: 0.14)
              : theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.35,
                ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? category.color : theme.colorScheme.outline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              CategoryIcons.of(category.icon),
              size: 16,
              color: selected ? category.color : theme.colorScheme.onSurface,
            ),
            const SizedBox(width: 6),
            Text(
              category.name,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? category.color : theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
