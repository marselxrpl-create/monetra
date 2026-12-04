import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../features/budgets/budgets_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/savings/savings_screen.dart';
import '../features/statistics/statistics_screen.dart';
import '../features/transactions/transaction_form_sheet.dart';
import '../features/transactions/transactions_screen.dart';

/// Bottom navigation host for the five main sections.
class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  void _select(int index) => setState(() => _index = index);

  Future<void> _addTransaction() async {
    final bool? saved = await showTransactionFormSheet(context);
    if (!mounted || saved != true) return;
    AppSnackBar.success(context, 'Transaksi tersimpan ke database lokal');
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = <Widget>[
      DashboardScreen(onOpenTab: _select, onAddTransaction: _addTransaction),
      const TransactionsScreen(),
      const StatisticsScreen(),
      const BudgetsScreen(),
      const SavingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      floatingActionButton: _index == 0 || _index == 1
          ? FloatingActionButton.extended(
              onPressed: _addTransaction,
              backgroundColor: AppColors.emerald,
              foregroundColor: AppColors.darkNavy,
              elevation: 3,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Catat',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_vert_rounded),
            selectedIcon: Icon(Icons.swap_vert_circle_rounded),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(Icons.insert_chart_outlined_rounded),
            selectedIcon: Icon(Icons.insert_chart_rounded),
            label: 'Statistik',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: 'Anggaran',
          ),
          NavigationDestination(
            icon: Icon(Icons.flag_outlined),
            selectedIcon: Icon(Icons.flag_rounded),
            label: 'Tabungan',
          ),
        ],
      ),
    );
  }
}
