import 'dart:io';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/transaction.dart';
import '../models/user.dart';
import 'database_service.dart';
import 'analytics_service.dart';
import '../utils/constants.dart';

class ReportService {
  final _db = DatabaseService.instance;
  final _analytics = AnalyticsService();

  Future<ReportResult> generatePdfReport({
    required User user,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final transactions = await _db.getTransactions(
        userId: user.id!,
        startDate: startDate,
        endDate: endDate,
      );

      if (transactions.isEmpty) {
        return ReportResult.error('No transactions found in selected date range.');
      }

      final summary = await _analytics.getSummary(user.id!,
          startDate: startDate, endDate: endDate);

      // Group by category for expense breakdown
      final expensesByCategory = <String, double>{};
      for (final tx in transactions.where((t) => t.isExpense)) {
        expensesByCategory[tx.category] =
            (expensesByCategory[tx.category] ?? 0) + tx.amount;
      }

      final pdf = pw.Document();

      pdf.addPage(pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          // Header
          pw.Container(
            padding: const pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#1E3A5F'),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Personal Finance Report',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Account: ${user.username}  |  '
                  '${DateFormat('dd MMM yyyy').format(startDate)} – '
                  '${DateFormat('dd MMM yyyy').format(endDate)}',
                  style: const pw.TextStyle(
                    color: PdfColors.white70,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // Summary Cards
          pw.Text('Financial Summary',
              style: pw.TextStyle(
                  fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),
          pw.Row(children: [
            _pdfSummaryCard('Total Income',
                'Rs. ${summary.income.toStringAsFixed(2)}', PdfColor.fromHex('#00C896')),
            pw.SizedBox(width: 10),
            _pdfSummaryCard('Total Expenses',
                'Rs. ${summary.expense.toStringAsFixed(2)}', PdfColor.fromHex('#E63946')),
            pw.SizedBox(width: 10),
            _pdfSummaryCard('Net Savings',
                'Rs. ${summary.savings.toStringAsFixed(2)}',
                summary.savings >= 0
                    ? PdfColor.fromHex('#2D5F8A')
                    : PdfColor.fromHex('#E63946')),
          ]),
          pw.SizedBox(height: 20),

          // Expense by Category
          if (expensesByCategory.isNotEmpty) ...[
            pw.Text('Expense by Category',
                style: pw.TextStyle(
                    fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(3),
                1: const pw.FlexColumnWidth(2),
                2: const pw.FlexColumnWidth(2),
              },
              children: [
                pw.TableRow(
                  decoration:
                      const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _pdfCell('Category', bold: true),
                    _pdfCell('Amount (Rs.)', bold: true),
                    _pdfCell('% of Total', bold: true),
                  ],
                ),
                ...expensesByCategory.entries.map((e) => pw.TableRow(children: [
                      _pdfCell(e.key),
                      _pdfCell(e.value.toStringAsFixed(2)),
                      _pdfCell(
                          summary.expense > 0
                              ? '${(e.value / summary.expense * 100).toStringAsFixed(1)}%'
                              : '0%'),
                    ])),
              ],
            ),
            pw.SizedBox(height: 20),
          ],

          // Transaction List
          pw.Text('Transaction Details',
              style: pw.TextStyle(
                  fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            columnWidths: {
              0: const pw.FlexColumnWidth(2),
              1: const pw.FlexColumnWidth(2),
              2: const pw.FlexColumnWidth(3),
              3: const pw.FlexColumnWidth(2),
              4: const pw.FlexColumnWidth(1),
            },
            children: [
              pw.TableRow(
                decoration:
                    const pw.BoxDecoration(color: PdfColors.grey200),
                children: [
                  _pdfCell('Date', bold: true),
                  _pdfCell('Type', bold: true),
                  _pdfCell('Category', bold: true),
                  _pdfCell('Amount (Rs.)', bold: true),
                  _pdfCell('Notes', bold: true),
                ],
              ),
              ...transactions.map((tx) => pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: tx.isIncome
                          ? PdfColor.fromHex('#F0FFF8')
                          : PdfColor.fromHex('#FFF0F0'),
                    ),
                    children: [
                      _pdfCell(DateFormat('dd/MM/yyyy').format(tx.date)),
                      _pdfCell(tx.isIncome ? 'Income' : 'Expense'),
                      _pdfCell(tx.category),
                      _pdfCell(tx.amount.toStringAsFixed(2)),
                      _pdfCell(tx.notes ?? ''),
                    ],
                  )),
            ],
          ),
          pw.SizedBox(height: 20),

          // Footer
          pw.Divider(),
          pw.Text(
            'Generated by Personal Finance Manager on '
            '${DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now())}',
            style: const pw.TextStyle(color: PdfColors.grey, fontSize: 9),
          ),
        ],
      ));

      final bytes = await pdf.save();

      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Financial Report',
        fileName:
            'finance_report_${DateFormat('yyyyMMdd').format(startDate)}_${DateFormat('yyyyMMdd').format(endDate)}.pdf',
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (savePath == null) {
        return ReportResult.error('Export cancelled.');
      }

      final file = File(savePath);
      await file.writeAsBytes(bytes);
      return ReportResult.success('PDF report saved to:\n$savePath');
    } catch (e) {
      return ReportResult.error('Failed to generate PDF: $e');
    }
  }

  Future<ReportResult> generateCsvReport({
    required User user,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final transactions = await _db.getTransactions(
        userId: user.id!,
        startDate: startDate,
        endDate: endDate,
      );

      if (transactions.isEmpty) {
        return ReportResult.error('No transactions found in selected date range.');
      }

      final rows = <List<dynamic>>[
        ['Date', 'Type', 'Category', 'Amount (Rs.)', 'Notes'],
        ...transactions.map((tx) => [
              DateFormat('dd/MM/yyyy').format(tx.date),
              tx.isIncome ? 'Income' : 'Expense',
              tx.category,
              tx.amount.toStringAsFixed(2),
              tx.notes ?? '',
            ]),
        [],
        ['Summary'],
        ['Period', '${DateFormat('dd/MM/yyyy').format(startDate)} - ${DateFormat('dd/MM/yyyy').format(endDate)}'],
        ['Total Income', transactions.where((t) => t.isIncome).fold(0.0, (s, t) => s + t.amount).toStringAsFixed(2)],
        ['Total Expenses', transactions.where((t) => t.isExpense).fold(0.0, (s, t) => s + t.amount).toStringAsFixed(2)],
        ['Net Savings', (transactions.where((t) => t.isIncome).fold(0.0, (s, t) => s + t.amount) -
            transactions.where((t) => t.isExpense).fold(0.0, (s, t) => s + t.amount)).toStringAsFixed(2)],
      ];

      final csv = const ListToCsvConverter().convert(rows);

      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save CSV Report',
        fileName:
            'finance_report_${DateFormat('yyyyMMdd').format(startDate)}_${DateFormat('yyyyMMdd').format(endDate)}.csv',
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (savePath == null) {
        return ReportResult.error('Export cancelled.');
      }

      final file = File(savePath);
      await file.writeAsString(csv);
      return ReportResult.success('CSV report saved to:\n$savePath');
    } catch (e) {
      return ReportResult.error('Failed to generate CSV: $e');
    }
  }

  pw.Widget _pdfSummaryCard(String label, String value, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: color,
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label,
                style: const pw.TextStyle(
                    color: PdfColors.white70, fontSize: 10)),
            pw.SizedBox(height: 4),
            pw.Text(value,
                style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  pw.Widget _pdfCell(String text, {bool bold = false}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        child: pw.Text(
          text,
          style: bold
              ? pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)
              : const pw.TextStyle(fontSize: 9),
        ),
      );
}

class ReportResult {
  final bool success;
  final String message;
  ReportResult._({required this.success, required this.message});
  factory ReportResult.success(String msg) =>
      ReportResult._(success: true, message: msg);
  factory ReportResult.error(String msg) =>
      ReportResult._(success: false, message: msg);
}
