import 'package:flutter/material.dart';
import 'package:personal_finance_manager/models/budget.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/app_state.dart';
import '../../services/analytics_service.dart';
import '../../models/transaction.dart';
import '../../utils/app_theme.dart';
import '../../utils/constants.dart';
import '../../widgets/common_widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final summary = state.currentMonthSummary;
    final now = state.selectedMonth;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: RefreshIndicator(
        onRefresh: () => state.loadAllData(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good ${_greeting()}, ${state.user?.username ?? ''}!',
                        style: const TextStyle(
                            color: AppTheme.textSecondary, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Financial Overview',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  // Month Picker
                  _MonthPicker(selected: now),
                ],
              ),
              const SizedBox(height: 24),

              // Summary Cards
              Row(
                children: [
                  Expanded(
                    child: SummaryCard(
                      title: 'Total Income',
                      value: Formatters.currency(summary?.income ?? 0),
                      subtitle: DateFormat('MMMM yyyy').format(now),
                      icon: Icons.arrow_circle_up_rounded,
                      color: AppTheme.income,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SummaryCard(
                      title: 'Total Expenses',
                      value: Formatters.currency(summary?.expense ?? 0),
                      subtitle: DateFormat('MMMM yyyy').format(now),
                      icon: Icons.arrow_circle_down_rounded,
                      color: AppTheme.expense,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SummaryCard(
                      title: 'Net Savings',
                      value: Formatters.currency(summary?.savings ?? 0),
                      subtitle: (summary?.savings ?? 0) >= 0
                          ? 'You\'re saving money!'
                          : 'Overspending!',
                      icon: Icons.savings_rounded,
                      color: (summary?.savings ?? 0) >= 0
                          ? AppTheme.success
                          : AppTheme.danger,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Budget Alerts
              if (state.budgetStatuses.any((b) => b.isExceeded))
                _BudgetAlertBanner(statuses: state.budgetStatuses
                    .where((b) => b.isExceeded)
                    .toList(), budgetStatuses: [],),

              // Savings Rate
              if (summary != null && summary.income > 0) ...[
                _SavingsRateCard(summary: summary),
                const SizedBox(height: 24),
              ],

              // Recent Transactions
              const SectionHeader(title: 'Recent Transactions'),
              const SizedBox(height: 16),
              _RecentTransactions(
                  transactions: state.transactions.take(8).toList()),
            ],
          ),
        ),
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'morning';
    if (hour < 17) return 'afternoon';
    return 'evening';
  }
}

class _MonthPicker extends StatelessWidget {
  final DateTime selected;
  const _MonthPicker({required this.selected});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () {
            final prev =
                DateTime(selected.year, selected.month - 1);
            context.read<AppState>().setSelectedMonth(prev);
          },
        ),
        Text(
          DateFormat('MMMM yyyy').format(selected),
          style: const TextStyle(
              fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () {
            final next =
                DateTime(selected.year, selected.month + 1);
            if (!next.isAfter(DateTime.now())) {
              context.read<AppState>().setSelectedMonth(next);
            }
          },
        ),
      ],
    );
  }
}

class _SavingsRateCard extends StatelessWidget {
  final FinancialSummary summary;
  const _SavingsRateCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final rate =
        summary.income > 0 ? (summary.savings / summary.income * 100) : 0.0;
    final safeRate = rate.clamp(0.0, 100.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Savings Rate',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                Text(
                  Formatters.percentage(rate),
                  style: TextStyle(
                    color: rate >= 20
                        ? AppTheme.success
                        : rate >= 0
                            ? AppTheme.warning
                            : AppTheme.danger,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: safeRate / 100,
                minHeight: 10,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(
                  rate >= 20
                      ? AppTheme.success
                      : rate >= 0
                          ? AppTheme.warning
                          : AppTheme.danger,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              rate >= 20
                  ? 'Excellent! You\'re saving over 20% of your income.'
                  : rate >= 10
                      ? 'Good progress. Aim for 20% savings rate.'
                      : rate >= 0
                          ? 'You can improve your savings rate.'
                          : 'Warning: Expenses exceed income this month!',
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetAlertBanner extends StatelessWidget {
  final List budgetStatuses;
  const _BudgetAlertBanner({required this.budgetStatuses, required List<BudgetStatus> statuses});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.danger.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.danger.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: AppTheme.danger, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Budget Exceeded!',
                  style: TextStyle(
                      color: AppTheme.danger,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
                Text(
                  '${budgetStatuses.length} budget(s) have been exceeded this month.',
                  style: const TextStyle(
                      color: AppTheme.danger, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentTransactions extends StatelessWidget {
  final List<Transaction> transactions;
  const _RecentTransactions({required this.transactions});

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return const EmptyState(
        title: 'No Transactions Yet',
        message: 'Start by adding your first income or expense.',
        icon: Icons.receipt_long,
      );
    }
    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: transactions.length,
        separatorBuilder: (_, __) =>
            const Divider(height: 1, indent: 72),
        itemBuilder: (context, i) {
          final tx = transactions[i];
          return ListTile(
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: tx.isIncome
                    ? AppTheme.income.withOpacity(0.12)
                    : AppTheme.expense.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                tx.isIncome
                    ? Icons.arrow_circle_up_rounded
                    : Icons.arrow_circle_down_rounded,
                color:
                    tx.isIncome ? AppTheme.income : AppTheme.expense,
                size: 22,
              ),
            ),
            title: Text(tx.category,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              '${Formatters.date(tx.date)}${tx.notes != null ? ' · ${tx.notes}' : ''}',
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 12),
            ),
            trailing: Text(
              '${tx.isIncome ? '+' : '-'} ${Formatters.currency(tx.amount)}',
              style: TextStyle(
                color:
                    tx.isIncome ? AppTheme.income : AppTheme.expense,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          );
        },
      ),
    );
  }
}
