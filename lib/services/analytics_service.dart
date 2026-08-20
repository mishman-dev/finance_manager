import '../models/transaction.dart';
import 'database_service.dart';

class AnalyticsService {
  final _db = DatabaseService.instance;

  // ─── Financial Summary ────────────────────────────────────────────────────────

  Future<FinancialSummary> getSummary(int userId,
      {DateTime? startDate, DateTime? endDate}) async {
    final income = await _db.sumTransactions(
      userId: userId,
      type: TransactionType.income,
      startDate: startDate,
      endDate: endDate,
    );
    final expense = await _db.sumTransactions(
      userId: userId,
      type: TransactionType.expense,
      startDate: startDate,
      endDate: endDate,
    );
    return FinancialSummary(
      income: income,
      expense: expense,
      savings: income - expense,
    );
  }

  // ─── Monthly Trend Data ───────────────────────────────────────────────────────

  Future<List<MonthlyData>> getMonthlyTrend(int userId,
      {int months = 6}) async {
    final raw = await _db.getMonthlyTotals(userId, months);
    return raw.map((r) {
      final parts = (r['month'] as String).split('-');
      return MonthlyData(
        year: int.parse(parts[0]),
        month: int.parse(parts[1]),
        income: r['income'] as double,
        expense: r['expense'] as double,
      );
    }).toList();
  }

  // ─── Category Analysis ────────────────────────────────────────────────────────

  Future<List<CategoryData>> getCategoryBreakdown(
      int userId, int month, int year) async {
    final raw = await _db.getCategoryTotals(userId, month, year);
    final total =
        raw.fold<double>(0.0, (sum, r) => sum + (r['total'] as double));
    return raw
        .map((r) => CategoryData(
              category: r['category'] as String,
              amount: r['total'] as double,
              percentage: total > 0
                  ? ((r['total'] as double) / total) * 100
                  : 0,
            ))
        .toList();
  }

  Future<List<CategoryData>> getAllTimeCategoryBreakdown(int userId) async {
    final raw = await _db.getAllTimeCategoryTotals(userId);
    final total =
        raw.fold<double>(0.0, (sum, r) => sum + (r['total'] as double));
    return raw
        .map((r) => CategoryData(
              category: r['category'] as String,
              amount: r['total'] as double,
              percentage:
                  total > 0 ? ((r['total'] as double) / total) * 100 : 0,
            ))
        .toList();
  }

  // ─── Trend Analysis (slope + anomalies) ──────────────────────────────────────

  TrendAnalysis analyzeTrend(List<MonthlyData> data) {
    if (data.length < 2) {
      return TrendAnalysis(
        direction: TrendDirection.stable,
        incomeSlope: 0,
        expenseSlope: 0,
        anomalies: [],
        averageIncome: data.isEmpty ? 0 : data.first.income,
        averageExpense: data.isEmpty ? 0 : data.first.expense,
      );
    }

    final n = data.length.toDouble();
    final avgIncome = data.map((d) => d.income).reduce((a, b) => a + b) / n;
    final avgExpense = data.map((d) => d.expense).reduce((a, b) => a + b) / n;

    // Linear slope for expenses (rise over run)
    double sumXY = 0, sumX = 0, sumX2 = 0;
    for (int i = 0; i < data.length; i++) {
      sumXY += i * data[i].expense;
      sumX += i;
      sumX2 += i * i;
    }
    final expenseSlope =
        (n * sumXY - sumX * data.map((d) => d.expense).reduce((a, b) => a + b)) /
            (n * sumX2 - sumX * sumX);

    double sumXYi = 0;
    for (int i = 0; i < data.length; i++) {
      sumXYi += i * data[i].income;
    }
    final incomeSlope =
        (n * sumXYi - sumX * data.map((d) => d.income).reduce((a, b) => a + b)) /
            (n * sumX2 - sumX * sumX);

    // Detect anomalies (> 1.5x average)
    final anomalies = <String>[];
    for (final d in data) {
      if (avgExpense > 0 && d.expense > avgExpense * 1.5) {
        anomalies.add(
            '${d.monthLabel}: High spending detected (Rs. ${d.expense.toStringAsFixed(0)})');
      }
    }

    TrendDirection direction;
    if (expenseSlope > avgExpense * 0.05) {
      direction = TrendDirection.increasing;
    } else if (expenseSlope < -avgExpense * 0.05) {
      direction = TrendDirection.decreasing;
    } else {
      direction = TrendDirection.stable;
    }

    return TrendAnalysis(
      direction: direction,
      incomeSlope: incomeSlope,
      expenseSlope: expenseSlope,
      anomalies: anomalies,
      averageIncome: avgIncome,
      averageExpense: avgExpense,
    );
  }

  // ─── Smart Savings Prediction ─────────────────────────────────────────────────

  SavingsPrediction predictSavings(List<MonthlyData> data) {
    if (data.isEmpty) {
      return SavingsPrediction(
          predictedIncome: 0, predictedExpense: 0, predictedSavings: 0, confidence: 0);
    }

    final recent = data.length >= 3 ? data.sublist(data.length - 3) : data;
    final n = recent.length.toDouble();

    final avgIncome = recent.map((d) => d.income).reduce((a, b) => a + b) / n;
    final avgExpense = recent.map((d) => d.expense).reduce((a, b) => a + b) / n;

    // Trend component from first to last
    final incomeTrend = recent.length > 1
        ? (recent.last.income - recent.first.income) / (recent.length - 1)
        : 0.0;
    final expenseTrend = recent.length > 1
        ? (recent.last.expense - recent.first.expense) / (recent.length - 1)
        : 0.0;

    final predictedIncome = (avgIncome + incomeTrend).clamp(0.0, double.infinity);
    final predictedExpense =
        (avgExpense + expenseTrend).clamp(0.0, double.infinity);
    final predictedSavings = predictedIncome - predictedExpense;

    // Confidence: higher with more data
    final confidence = (data.length / 12.0).clamp(0.1, 1.0);

    return SavingsPrediction(
      predictedIncome: predictedIncome,
      predictedExpense: predictedExpense,
      predictedSavings: predictedSavings,
      confidence: confidence,
    );
  }
}

// ─── Data Classes ────────────────────────────────────────────────────────────────

class FinancialSummary {
  final double income;
  final double expense;
  final double savings;
  FinancialSummary(
      {required this.income,
      required this.expense,
      required this.savings});
}

class MonthlyData {
  final int year;
  final int month;
  final double income;
  final double expense;
  MonthlyData(
      {required this.year,
      required this.month,
      required this.income,
      required this.expense});

  double get savings => income - expense;

  String get monthLabel {
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return '${months[this.month - 1]} $year';
  }
}

class CategoryData {
  final String category;
  final double amount;
  final double percentage;
  CategoryData(
      {required this.category,
      required this.amount,
      required this.percentage});
}

enum TrendDirection { increasing, decreasing, stable }

class TrendAnalysis {
  final TrendDirection direction;
  final double incomeSlope;
  final double expenseSlope;
  final List<String> anomalies;
  final double averageIncome;
  final double averageExpense;

  TrendAnalysis({
    required this.direction,
    required this.incomeSlope,
    required this.expenseSlope,
    required this.anomalies,
    required this.averageIncome,
    required this.averageExpense,
  });

  String get directionLabel {
    switch (direction) {
      case TrendDirection.increasing:
        return '📈 Spending Increasing';
      case TrendDirection.decreasing:
        return '📉 Spending Decreasing';
      case TrendDirection.stable:
        return '➡️ Spending Stable';
    }
  }
}

class SavingsPrediction {
  final double predictedIncome;
  final double predictedExpense;
  final double predictedSavings;
  final double confidence; // 0.0 - 1.0

  SavingsPrediction({
    required this.predictedIncome,
    required this.predictedExpense,
    required this.predictedSavings,
    required this.confidence,
  });

  String get confidenceLabel {
    if (confidence >= 0.8) return 'High';
    if (confidence >= 0.4) return 'Medium';
    return 'Low';
  }
}
