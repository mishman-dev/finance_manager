import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/app_state.dart';
import '../../services/report_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/constants.dart';
import '../../widgets/common_widgets.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _reportService = ReportService();
  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _endDate = DateTime.now();
  bool _isGenerating = false;
  String? _lastMessage;
  bool _lastSuccess = false;

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppTheme.accent),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_startDate.isAfter(_endDate)) _endDate = _startDate;
        } else {
          _endDate = picked;
          if (_endDate.isBefore(_startDate)) _startDate = _endDate;
        }
      });
    }
  }

  Future<void> _generatePdf() async {
    setState(() {
      _isGenerating = true;
      _lastMessage = null;
    });
    final user = context.read<AppState>().user!;
    final result = await _reportService.generatePdfReport(
      user: user,
      startDate: _startDate,
      endDate: _endDate,
    );
    setState(() {
      _isGenerating = false;
      _lastMessage = result.message;
      _lastSuccess = result.success;
    });
  }

  Future<void> _generateCsv() async {
    setState(() {
      _isGenerating = true;
      _lastMessage = null;
    });
    final user = context.read<AppState>().user!;
    final result = await _reportService.generateCsvReport(
      user: user,
      startDate: _startDate,
      endDate: _endDate,
    );
    setState(() {
      _isGenerating = false;
      _lastMessage = result.message;
      _lastSuccess = result.success;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final summary = state.currentMonthSummary;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: LoadingOverlay(
        isLoading: _isGenerating,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Reports',
                  style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary)),
              const SizedBox(height: 8),
              const Text(
                'Generate and export financial reports as PDF or CSV.',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 24),

              // Date Range Selector
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(title: 'Select Date Range'),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _DateButton(
                              label: 'From',
                              date: _startDate,
                              onTap: () => _pickDate(true),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Icon(Icons.arrow_forward,
                              color: AppTheme.textSecondary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _DateButton(
                              label: 'To',
                              date: _endDate,
                              onTap: () => _pickDate(false),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Quick range buttons
                      Wrap(
                        spacing: 8,
                        children: [
                          _QuickRangeChip(
                            label: 'This Month',
                            onTap: () => setState(() {
                              final now = DateTime.now();
                              _startDate = DateTime(now.year, now.month, 1);
                              _endDate = now;
                            }),
                          ),
                          _QuickRangeChip(
                            label: 'Last Month',
                            onTap: () => setState(() {
                              final now = DateTime.now();
                              _startDate =
                                  DateTime(now.year, now.month - 1, 1);
                              _endDate =
                                  DateTime(now.year, now.month, 0);
                            }),
                          ),
                          _QuickRangeChip(
                            label: 'Last 3 Months',
                            onTap: () => setState(() {
                              final now = DateTime.now();
                              _startDate = DateTime(
                                  now.year, now.month - 3, 1);
                              _endDate = now;
                            }),
                          ),
                          _QuickRangeChip(
                            label: 'This Year',
                            onTap: () => setState(() {
                              final now = DateTime.now();
                              _startDate = DateTime(now.year, 1, 1);
                              _endDate = now;
                            }),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Export Buttons
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(title: 'Export Format'),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _ExportButton(
                              icon: Icons.picture_as_pdf,
                              label: 'Export as PDF',
                              subtitle: 'Formatted report with charts',
                              color: AppTheme.danger,
                              onTap: _generatePdf,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _ExportButton(
                              icon: Icons.table_chart,
                              label: 'Export as CSV',
                              subtitle: 'Raw data for spreadsheets',
                              color: AppTheme.success,
                              onTap: _generateCsv,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Result Message
              if (_lastMessage != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _lastSuccess
                        ? AppTheme.success.withOpacity(0.1)
                        : AppTheme.danger.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _lastSuccess
                          ? AppTheme.success.withOpacity(0.3)
                          : AppTheme.danger.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _lastSuccess
                            ? Icons.check_circle_outline
                            : Icons.error_outline,
                        color:
                            _lastSuccess ? AppTheme.success : AppTheme.danger,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _lastMessage!,
                          style: TextStyle(
                            color: _lastSuccess
                                ? AppTheme.success
                                : AppTheme.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Current Month Summary Preview
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(title: 'Current Month Summary'),
                      const SizedBox(height: 16),
                      if (summary != null) ...[
                        _SummaryRow(
                          label: 'Total Income',
                          value: Formatters.currency(summary.income),
                          color: AppTheme.income,
                        ),
                        const Divider(height: 20),
                        _SummaryRow(
                          label: 'Total Expenses',
                          value: Formatters.currency(summary.expense),
                          color: AppTheme.expense,
                        ),
                        const Divider(height: 20),
                        _SummaryRow(
                          label: 'Net Savings',
                          value: Formatters.currency(summary.savings),
                          color: summary.savings >= 0
                              ? AppTheme.success
                              : AppTheme.danger,
                        ),
                        const Divider(height: 20),
                        _SummaryRow(
                          label: 'Savings Rate',
                          value: summary.income > 0
                              ? Formatters.percentage(
                                  summary.savings / summary.income * 100)
                              : '0%',
                          color: AppTheme.primary,
                        ),
                      ] else
                        const Text('No data available.',
                            style:
                                TextStyle(color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  final String label;
  final DateTime date;
  final VoidCallback onTap;

  const _DateButton({
    required this.label,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
                fontSize: 13)),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today,
                    size: 16, color: AppTheme.textSecondary),
                const SizedBox(width: 8),
                Text(DateFormat('dd MMM yyyy').format(date),
                    style: const TextStyle(fontSize: 14)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickRangeChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _QuickRangeChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      onPressed: onTap,
      backgroundColor: AppTheme.accent.withOpacity(0.1),
      labelStyle: const TextStyle(color: AppTheme.accent),
    );
  }
}

class _ExportButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ExportButton({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: color,
                          fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: const TextStyle(
                          color: AppTheme.textSecondary, fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.download, color: color),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _SummaryRow(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 14)),
        Text(value,
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 16)),
      ],
    );
  }
}
