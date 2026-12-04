import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/utils/app_date.dart';
import '../../core/utils/money.dart';
import '../../core/utils/thousands_input_formatter.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../../core/widgets/gradient_button.dart';
import '../../data/models/savings_goal_model.dart';
import '../../state/finance_provider.dart';

/// Opens the create/edit savings goal sheet. Returns `true` when saved.
Future<bool?> showGoalFormSheet(
  BuildContext context, {
  SavingsGoalModel? existing,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => GoalFormSheet(existing: existing),
  );
}

class GoalFormSheet extends StatefulWidget {
  const GoalFormSheet({super.key, this.existing});

  final SavingsGoalModel? existing;

  @override
  State<GoalFormSheet> createState() => _GoalFormSheetState();
}

class _GoalFormSheetState extends State<GoalFormSheet> {
  late final TextEditingController _name;
  late final TextEditingController _amount;
  DateTime? _targetDate;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _amount = TextEditingController(
      text: widget.existing == null
          ? ''
          : Money.input(widget.existing!.targetAmount),
    );
    _targetDate = widget.existing?.targetDate;
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? now.add(const Duration(days: 90)),
      firstDate: now,
      lastDate: DateTime(now.year + 20),
      helpText: 'Target tanggal (opsional)',
    );
    if (picked == null) return;
    setState(() => _targetDate = AppDate.dateOnly(picked));
  }

  Future<void> _save() async {
    final String name = _name.text.trim();
    if (name.isEmpty) {
      AppSnackBar.warning(context, 'Nama target tidak boleh kosong');
      return;
    }
    final int? amount = Money.parse(_amount.text);
    if (amount == null) {
      AppSnackBar.warning(context, 'Jumlah target harus lebih dari Rp0');
      return;
    }

    setState(() => _saving = true);
    final NavigatorState navigator = Navigator.of(context);
    final FinanceProvider finance = context.read<FinanceProvider>();
    try {
      if (_isEditing) {
        await finance.updateGoal(
          widget.existing!.copyWith(
            name: name,
            targetAmount: amount,
            targetDate: _targetDate,
            clearTargetDate: _targetDate == null,
          ),
        );
      } else {
        await finance.createGoal(
          name: name,
          targetAmount: amount,
          targetDate: _targetDate,
        );
      }
      if (!mounted) return;
      navigator.pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppSnackBar.error(context, 'Gagal menyimpan target: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    _isEditing ? 'Edit target' : 'Target tabungan baru',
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
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 40,
              decoration: const InputDecoration(
                labelText: 'Nama target',
                hintText: 'Contoh: Beli laptop',
                prefixIcon: Icon(Icons.flag_rounded),
                counterText: '',
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              inputFormatters: const <TextInputFormatter>[
                ThousandsInputFormatter(),
              ],
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                labelText: 'Jumlah target',
                prefixText: '${Money.symbol} ',
                hintText: '0',
              ),
            ),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _pickDate,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Target tanggal (opsional)',
                  prefixIcon: const Icon(Icons.event_rounded, size: 18),
                  suffixIcon: _targetDate == null
                      ? null
                      : IconButton(
                          onPressed: () => setState(() => _targetDate = null),
                          icon: const Icon(Icons.close_rounded, size: 16),
                        ),
                ),
                child: Text(
                  _targetDate == null
                      ? 'Tanpa batas waktu'
                      : AppDate.long(_targetDate!),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),
            const SizedBox(height: 22),
            GradientButton(
              label: _isEditing ? 'Simpan target' : 'Buat target',
              icon: Icons.check_rounded,
              busy: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the add-contribution sheet. Returns `true` when saved.
Future<bool?> showContributionSheet(
  BuildContext context, {
  required int goalId,
  required String goalName,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ContributionSheet(goalId: goalId, goalName: goalName),
  );
}

class ContributionSheet extends StatefulWidget {
  const ContributionSheet({
    super.key,
    required this.goalId,
    required this.goalName,
  });

  final int goalId;
  final String goalName;

  @override
  State<ContributionSheet> createState() => _ContributionSheetState();
}

class _ContributionSheetState extends State<ContributionSheet> {
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _note = TextEditingController();
  DateTime _date = AppDate.today();
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;
    setState(() => _date = AppDate.dateOnly(picked));
  }

  Future<void> _save() async {
    final int? amount = Money.parse(_amount.text);
    if (amount == null) {
      AppSnackBar.warning(context, 'Nominal kontribusi harus lebih dari Rp0');
      return;
    }
    setState(() => _saving = true);
    final NavigatorState navigator = Navigator.of(context);
    final FinanceProvider finance = context.read<FinanceProvider>();
    try {
      await finance.addContribution(
        goalId: widget.goalId,
        amount: amount,
        date: _date,
        note: _note.text,
      );
      if (!mounted) return;
      navigator.pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppSnackBar.error(context, 'Gagal menambah kontribusi: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Tambah tabungan',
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
            Text(widget.goalName, style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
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
                labelText: 'Nominal',
                prefixText: '${Money.symbol} ',
                hintText: '0',
              ),
            ),
            const SizedBox(height: 14),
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
            const SizedBox(height: 14),
            TextField(
              controller: _note,
              maxLength: 100,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                counterText: '',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
            ),
            const SizedBox(height: 12),
            GradientButton(
              label: 'Simpan kontribusi',
              icon: Icons.savings_rounded,
              busy: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
