import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/transaction.dart';
import '../../services/app_state.dart';
import '../../utils/app_theme.dart';
import '../../utils/constants.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/transaction_form_dialog.dart';

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key});

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  String? _filterCategory;
  String _sortBy = 'date';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    var transactions = state.expenseTransactions;

    if (_filterCategory != null) {
      transactions =
          transactions.where((t) => t.category == _filterCategory).toList();
    }
    if (_sortBy == 'amount') {
      transactions.sort((a, b) => b.amount.compareTo(a.amount));
    }

    final total =
        transactions.fold<double>(0, (sum, t) => sum + t.amount);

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
                const Text('Expenses',
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary)),
                ElevatedButton.icon(
                  onPressed: () => _showForm(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Expense'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.expense),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Summary Banner
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.expense, Color(0xFFC0002E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.arrow_circle_down_rounded,
                      color: Colors.white, size: 32),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Expenses',
                          style: TextStyle(
                              color: Colors.white70, fontSize: 13)),
                      Text(
                        Formatters.currency(total),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Transactions',
                          style: TextStyle(
                              color: Colors.white70, fontSize: 13)),
                      Text('${transactions.length}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Filters
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _filterCategory,
                    decoration: const InputDecoration(
                      hintText: 'Filter by category',
                      prefixIcon: Icon(Icons.filter_list),
                    ),
                    items: [
                      const DropdownMenuItem(
                          value: null, child: Text('All Categories')),
                      ...AppConstants.expenseCategories.map((c) =>
                          DropdownMenuItem(value: c, child: Text(c))),
                    ],
                    onChanged: (v) =>
                        setState(() => _filterCategory = v),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButtonFormField<String>(
                  value: _sortBy,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.sort),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'date', child: Text('Sort: Date')),
                    DropdownMenuItem(
                        value: 'amount', child: Text('Sort: Amount')),
                  ],
                  onChanged: (v) => setState(() => _sortBy = v!),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Expanded(
              child: transactions.isEmpty
                  ? EmptyState(
                      title: 'No Expense Records',
                      message:
                          'Tap "Add Expense" to record your first expense.',
                      icon: Icons.arrow_circle_down,
                      action: ElevatedButton(
                        onPressed: () => _showForm(context),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.expense),
                        child: const Text('Add Expense'),
                      ),
                    )
                  : Card(
                      child: ListView.separated(
                        itemCount: transactions.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, indent: 72),
                        itemBuilder: (context, i) =>
                            _ExpenseTile(
                          transaction: transactions[i],
                          onEdit: () =>
                              _showForm(context, tx: transactions[i]),
                          onDelete: () => _confirmDelete(
                              context, transactions[i]),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showForm(BuildContext context,
      {Transaction? tx}) async {
    await showDialog(
      context: context,
      builder: (_) => TransactionFormDialog(
        existing: tx,
        defaultType: TransactionType.expense,
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, Transaction tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Expense'),
        content: Text(
            'Delete expense of ${Formatters.currency(tx.amount)} from ${tx.category}?'),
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
      await context.read<AppState>().deleteTransaction(tx.id!);
    }
  }
}

class _ExpenseTile extends StatelessWidget {
  final Transaction transaction;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ExpenseTile({
    required this.transaction,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final tx = transaction;
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppTheme.expense.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.arrow_circle_down_rounded,
            color: AppTheme.expense, size: 22),
      ),
      title: Text(tx.category,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(Formatters.date(tx.date),
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 12)),
          if (tx.notes != null)
            Text(tx.notes!,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 11),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '- ${Formatters.currency(tx.amount)}',
            style: const TextStyle(
                color: AppTheme.expense,
                fontWeight: FontWeight.bold,
                fontSize: 15),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 18),
            onPressed: onEdit,
            tooltip: 'Edit',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 18),
            color: AppTheme.danger,
            onPressed: onDelete,
            tooltip: 'Delete',
          ),
        ],
      ),
    );
  }
}
