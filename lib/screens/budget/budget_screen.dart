import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/budget.dart';
import '../../services/app_state.dart';
import '../../utils/app_theme.dart';
import '../../utils/constants.dart';
import '../../widgets/common_widgets.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final statuses = state.budgetStatuses;
    final month = state.selectedMonth;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Budget Monitoring',
                        style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary)),
                    Text(
                      DateFormat('MMMM yyyy').format(month),
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () => _showAddBudget(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Set Budget'),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Exceeded Alerts
            if (statuses.any((s) => s.isExceeded)) ...[
              ...statuses.where((s) => s.isExceeded).map((s) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.danger.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppTheme.danger.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: AppTheme.danger, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${s.categoryLabel}: Budget exceeded by ${Formatters.currency(s.spent - s.budget.amount)}',
                            style: const TextStyle(
                                color: AppTheme.danger,
                                fontWeight: FontWeight.w600,
                                fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  )),
              const SizedBox(height: 8),
            ],

            Expanded(
              child: statuses.isEmpty
                  ? EmptyState(
                      title: 'No Budgets Set',
                      message:
                          'Set monthly budgets to track your spending limits.',
                      icon: Icons.account_balance_wallet,
                      action: ElevatedButton(
                        onPressed: () => _showAddBudget(context),
                        child: const Text('Set Budget'),
                      ),
                    )
                  : ListView.builder(
                      itemCount: statuses.length,
                      itemBuilder: (context, i) => _BudgetCard(
                        status: statuses[i],
                        onEdit: () => _showEditBudget(context, statuses[i].budget),
                        onDelete: () =>
                            _confirmDelete(context, statuses[i].budget),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddBudget(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (_) => const _BudgetFormDialog(),
    );
  }

  Future<void> _showEditBudget(
      BuildContext context, Budget budget) async {
    await showDialog(
      context: context,
      builder: (_) => _BudgetFormDialog(existing: budget),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, Budget budget) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Budget'),
        content: Text(
            'Delete ${budget.category ?? 'Overall'} budget of ${Formatters.currency(budget.amount)}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<AppState>().deleteBudget(budget.id!);
    }
  }
}

class _BudgetCard extends StatelessWidget {
  final BudgetStatus status;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _BudgetCard({
    required this.status,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final pct = status.percentage.clamp(0.0, 100.0);
    final color = status.isExceeded
        ? AppTheme.danger
        : pct >= 80
            ? AppTheme.warning
            : AppTheme.success;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    status.categoryLabel,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
                if (status.isExceeded)
                  const StatusBadge(
                      label: 'Exceeded', color: AppTheme.danger),
                if (!status.isExceeded && pct >= 80)
                  const StatusBadge(
                      label: 'Near Limit', color: AppTheme.warning),
                if (!status.isExceeded && pct < 80)
                  const StatusBadge(label: 'On Track', color: AppTheme.success),
                const SizedBox(width: 8),
                IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: onEdit),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  color: AppTheme.danger,
                  onPressed: onDelete,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Spent: ${Formatters.currency(status.spent)}',
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13),
                ),
                Text(
                  'Budget: ${Formatters.currency(status.budget.amount)}',
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct / 100,
                minHeight: 10,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${pct.toStringAsFixed(1)}% used',
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                Text(
                  status.isExceeded
                      ? 'Over by ${Formatters.currency(status.spent - status.budget.amount)}'
                      : 'Remaining: ${Formatters.currency(status.remaining)}',
                  style: TextStyle(color: color, fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetFormDialog extends StatefulWidget {
  final Budget? existing;
  const _BudgetFormDialog({this.existing});

  @override
  State<_BudgetFormDialog> createState() => _BudgetFormDialogState();
}

class _BudgetFormDialogState extends State<_BudgetFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  String? _category;
  bool _isLoading = false;

  final _allCategories = [
    'Overall',
    ...AppConstants.expenseCategories,
  ];

  @override
  void initState() {
    super.initState();
    final b = widget.existing;
    if (b != null) {
      _amountCtrl.text = b.amount.toStringAsFixed(2);
      _category = b.category ?? 'Overall';
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_category == null) return;

    setState(() => _isLoading = true);
    final state = context.read<AppState>();
    final month = state.selectedMonth;
    final amount = double.parse(_amountCtrl.text.trim());

    if (widget.existing != null) {
      final updated = widget.existing!.copyWith(
        category: _category == 'Overall' ? null : _category,
        amount: amount,
      );
      await state.updateBudget(updated);
    } else {
      final budget = Budget(
        userId: state.user!.id!,
        category: _category == 'Overall' ? null : _category,
        amount: amount,
        month: month.month,
        year: month.year,
        createdAt: DateTime.now(),
      );
      await state.addBudget(budget);
    }

    if (mounted) {
      setState(() => _isLoading = false);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: 420,
        padding: const EdgeInsets.all(28),
        child: LoadingOverlay(
          isLoading: _isLoading,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.existing != null ? 'Edit Budget' : 'Set Budget',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                AppDropdown<String>(
                  label: 'Budget Type',
                  value: _category,
                  items: _allCategories,
                  itemLabel: (c) =>
                      c == 'Overall' ? 'Overall Monthly Budget' : c,
                  onChanged: (v) => setState(() => _category = v),
                  validator: (v) =>
                      v == null ? 'Please select a budget type.' : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Budget Amount (Rs.)',
                  hint: '0.00',
                  controller: _amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  prefixIcon: const Icon(Icons.currency_rupee),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Amount is required.';
                    final n = double.tryParse(v);
                    if (n == null) return 'Enter a valid number.';
                    if (n <= 0) return 'Amount must be greater than zero.';
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _submit,
                        child: Text(widget.existing != null
                            ? 'Update Budget'
                            : 'Set Budget'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
