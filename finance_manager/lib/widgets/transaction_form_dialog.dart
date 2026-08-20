import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/transaction.dart';
import '../../services/app_state.dart';
import '../../utils/app_theme.dart';
import '../../utils/constants.dart';
import '../../widgets/common_widgets.dart';

class TransactionFormDialog extends StatefulWidget {
  final Transaction? existing;
  final TransactionType defaultType;

  const TransactionFormDialog({
    super.key,
    this.existing,
    this.defaultType = TransactionType.expense,
  });

  @override
  State<TransactionFormDialog> createState() => _TransactionFormDialogState();
}

class _TransactionFormDialogState extends State<TransactionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  late TransactionType _type;
  String? _category;
  late DateTime _date;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final tx = widget.existing;
    _type = tx?.type ?? widget.defaultType;
    _date = tx?.date ?? DateTime.now();
    _category = tx?.category;
    if (tx != null) {
      _amountCtrl.text = tx.amount.toStringAsFixed(2);
      _notesCtrl.text = tx.notes ?? '';
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  List<String> get _categories => _type == TransactionType.income
      ? AppConstants.incomeCategories
      : AppConstants.expenseCategories;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppTheme.accent),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_category == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please select a category.'),
          backgroundColor: AppTheme.danger));
      return;
    }

    setState(() => _isLoading = true);
    final state = context.read<AppState>();
    final amount = double.parse(_amountCtrl.text.trim());

    if (widget.existing != null) {
      final updated = widget.existing!.copyWith(
        type: _type,
        amount: amount,
        category: _category,
        date: _date,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );
      await state.updateTransaction(updated);
    } else {
      final tx = Transaction(
        userId: state.user!.id!,
        type: _type,
        amount: amount,
        category: _category!,
        date: _date,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        createdAt: DateTime.now(),
      );
      await state.addTransaction(tx);
    }

    if (mounted) {
      setState(() => _isLoading = false);
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: 480,
        padding: const EdgeInsets.all(28),
        child: LoadingOverlay(
          isLoading: _isLoading,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Title
                Text(
                  isEdit ? 'Edit Transaction' : 'Add Transaction',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),

                // Type Toggle
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                          child: _TypeButton(
                        label: 'Income',
                        icon: Icons.arrow_circle_up_rounded,
                        color: AppTheme.income,
                        selected: _type == TransactionType.income,
                        onTap: () => setState(() {
                          _type = TransactionType.income;
                          _category = null;
                        }),
                      )),
                      Expanded(
                          child: _TypeButton(
                        label: 'Expense',
                        icon: Icons.arrow_circle_down_rounded,
                        color: AppTheme.expense,
                        selected: _type == TransactionType.expense,
                        onTap: () => setState(() {
                          _type = TransactionType.expense;
                          _category = null;
                        }),
                      )),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Amount
                AppTextField(
                  label: 'Amount (Rs.)',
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
                const SizedBox(height: 16),

                // Category
                AppDropdown<String>(
                  label: 'Category',
                  value: _category,
                  items: _categories,
                  itemLabel: (c) => c,
                  onChanged: (v) => setState(() => _category = v),
                  validator: (v) =>
                      v == null ? 'Please select a category.' : null,
                ),
                const SizedBox(height: 16),

                // Date
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Date',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                            fontSize: 13)),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppTheme.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today,
                                size: 18, color: AppTheme.textSecondary),
                            const SizedBox(width: 10),
                            Text(
                              DateFormat('dd MMM yyyy').format(_date),
                              style: const TextStyle(fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Notes
                AppTextField(
                  label: 'Notes (Optional)',
                  hint: 'Add a short description...',
                  controller: _notesCtrl,
                  maxLines: 2,
                ),
                const SizedBox(height: 24),

                // Actions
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
                        child: Text(isEdit ? 'Update' : 'Add Transaction'),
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

class _TypeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _TypeButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: selected ? Colors.white : color, size: 18),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                  color: selected ? Colors.white : color,
                  fontWeight: FontWeight.w600,
                )),
          ],
        ),
      ),
    );
  }
}
