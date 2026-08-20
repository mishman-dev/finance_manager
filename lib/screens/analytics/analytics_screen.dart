import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/app_state.dart';
import '../../services/analytics_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/constants.dart';
import '../../widgets/common_widgets.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final _analytics = AnalyticsService();

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Analytics',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary)),
            const SizedBox(height: 20),
            TabBar(
              controller: _tabs,
              indicatorColor: AppTheme.accent,
              labelColor: AppTheme.accent,
              unselectedLabelColor: AppTheme.textSecondary,
              tabs: const [
                Tab(text: 'Trend Analysis'),
                Tab(text: 'Category Breakdown'),
                Tab(text: 'Savings Prediction'),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _TrendTab(state: state, analytics: _analytics),
                  _CategoryTab(state: state, analytics: _analytics),
                  _SavingsTab(state: state, analytics: _analytics),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Trend Analysis Tab ───────────────────────────────────────────────────────

class _TrendTab extends StatelessWidget {
  final AppState state;
  final AnalyticsService analytics;
  const _TrendTab({required this.state, required this.analytics});

  @override
  Widget build(BuildContext context) {
    final data = state.monthlyTrend;

    if (data.isEmpty) {
      return const EmptyState(
        title: 'Not Enough Data',
        message: 'Add transactions to see trend analysis.',
        icon: Icons.bar_chart,
      );
    }

    final trend = analytics.analyzeTrend(data);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Trend Summary Cards
          Row(children: [
            Expanded(
              child: _InsightCard(
                title: 'Spending Trend',
                value: trend.directionLabel,
                icon: Icons.trending_up,
                color: trend.direction == TrendDirection.increasing
                    ? AppTheme.danger
                    : trend.direction == TrendDirection.decreasing
                        ? AppTheme.success
                        : AppTheme.warning,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _InsightCard(
                title: 'Avg. Monthly Income',
                value: Formatters.currency(trend.averageIncome),
                icon: Icons.arrow_circle_up,
                color: AppTheme.income,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _InsightCard(
                title: 'Avg. Monthly Expense',
                value: Formatters.currency(trend.averageExpense),
                icon: Icons.arrow_circle_down,
                color: AppTheme.expense,
              ),
            ),
          ]),
          const SizedBox(height: 20),

          // Bar Chart
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Income vs Expenses (Last 6 Months)',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 240,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        barGroups: data.asMap().entries.map((e) {
                          final i = e.key;
                          final d = e.value;
                          return BarChartGroupData(x: i, barRods: [
                            BarChartRodData(
                              toY: d.income,
                              color: AppTheme.income,
                              width: 14,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            BarChartRodData(
                              toY: d.expense,
                              color: AppTheme.expense,
                              width: 14,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ]);
                        }).toList(),
                        titlesData: FlTitlesData(
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) {
                                final idx = v.toInt();
                                if (idx < 0 || idx >= data.length) {
                                  return const SizedBox();
                                }
                                return Text(
                                  data[idx].monthLabel.substring(0, 3),
                                  style: const TextStyle(fontSize: 11),
                                );
                              },
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 60,
                              getTitlesWidget: (v, _) => Text(
                                v >= 1000
                                    ? '${(v / 1000).toStringAsFixed(0)}K'
                                    : v.toStringAsFixed(0),
                                style: const TextStyle(fontSize: 10),
                              ),
                            ),
                          ),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                        ),
                        gridData: const FlGridData(show: true),
                        borderData: FlBorderData(show: false),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    _Legend(color: AppTheme.income, label: 'Income'),
                    const SizedBox(width: 20),
                    _Legend(color: AppTheme.expense, label: 'Expense'),
                  ]),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Anomalies
          if (trend.anomalies.isNotEmpty) ...[
            const SectionHeader(title: 'Spending Anomalies Detected'),
            const SizedBox(height: 10),
            ...trend.anomalies.map((a) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.warning.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppTheme.warning.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          color: AppTheme.warning, size: 18),
                      const SizedBox(width: 10),
                      Text(a,
                          style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

// ─── Category Breakdown Tab ───────────────────────────────────────────────────

class _CategoryTab extends StatefulWidget {
  final AppState state;
  final AnalyticsService analytics;
  const _CategoryTab({required this.state, required this.analytics});

  @override
  State<_CategoryTab> createState() => _CategoryTabState();
}

class _CategoryTabState extends State<_CategoryTab> {
  int _touchedIndex = -1;
  List<CategoryData>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = widget.state;
    final data = await widget.analytics.getAllTimeCategoryBreakdown(state.user!.id!);
    if (mounted) setState(() => _data = data);
  }

  @override
  Widget build(BuildContext context) {
    if (_data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_data!.isEmpty) {
      return const EmptyState(
        title: 'No Expense Data',
        message: 'Add expenses to see category breakdown.',
        icon: Icons.pie_chart,
      );
    }

    return SingleChildScrollView(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Pie chart
          Expanded(
            flex: 2,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text('Expense Categories',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 280,
                      child: PieChart(
                        PieChartData(
                          pieTouchData: PieTouchData(
                            touchCallback: (_, response) {
                              setState(() {
                                _touchedIndex =
                                    response?.touchedSection?.touchedSectionIndex ?? -1;
                              });
                            },
                          ),
                          sections: _data!.asMap().entries.map((e) {
                            final isTouched = e.key == _touchedIndex;
                            return PieChartSectionData(
                              color: AppTheme.chartColors[
                                  e.key % AppTheme.chartColors.length],
                              value: e.value.amount,
                              title: isTouched
                                  ? '${e.value.percentage.toStringAsFixed(1)}%'
                                  : '',
                              radius: isTouched ? 100 : 85,
                              titleStyle: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            );
                          }).toList(),
                          centerSpaceRadius: 40,
                          sectionsSpace: 2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Legend & Data
          Expanded(
            flex: 3,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Category Details',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 12),
                    ..._data!.asMap().entries.map((e) {
                      final color =
                          AppTheme.chartColors[e.key % AppTheme.chartColors.length];
                      final d = e.value;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Text(d.category,
                                    style: const TextStyle(fontSize: 13))),
                            Text(
                              Formatters.currency(d.amount),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 45,
                              child: Text(
                                Formatters.percentage(d.percentage),
                                style: TextStyle(
                                    color: color, fontSize: 12),
                                textAlign: TextAlign.right,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Savings Prediction Tab ───────────────────────────────────────────────────

class _SavingsTab extends StatelessWidget {
  final AppState state;
  final AnalyticsService analytics;
  const _SavingsTab({required this.state, required this.analytics});

  @override
  Widget build(BuildContext context) {
    final data = state.monthlyTrend;

    if (data.length < 2) {
      return const EmptyState(
        title: 'Not Enough Data',
        message:
            'At least 2 months of transactions are needed for predictions.',
        icon: Icons.savings,
      );
    }

    final prediction = analytics.predictSavings(data);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Prediction Cards
          Row(children: [
            Expanded(
              child: _InsightCard(
                title: 'Predicted Income (Next Month)',
                value: Formatters.currency(prediction.predictedIncome),
                icon: Icons.arrow_circle_up,
                color: AppTheme.income,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _InsightCard(
                title: 'Predicted Expenses (Next Month)',
                value: Formatters.currency(prediction.predictedExpense),
                icon: Icons.arrow_circle_down,
                color: AppTheme.expense,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _InsightCard(
                title: 'Estimated Savings (Next Month)',
                value: Formatters.currency(prediction.predictedSavings),
                icon: Icons.savings,
                color: prediction.predictedSavings >= 0
                    ? AppTheme.success
                    : AppTheme.danger,
              ),
            ),
          ]),
          const SizedBox(height: 16),

          // Confidence indicator
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Prediction Confidence',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: prediction.confidence,
                            minHeight: 10,
                            backgroundColor: Colors.grey.shade200,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                AppTheme.accent),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        prediction.confidenceLabel,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.accent),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Based on ${data.length} months of data using moving average and trend forecasting.',
                    style: const TextStyle(
                        color: AppTheme.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Historical savings line chart
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Historical Savings Trend',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 220,
                    child: LineChart(
                      LineChartData(
                        lineBarsData: [
                          LineChartBarData(
                            spots: data.asMap().entries.map((e) {
                              return FlSpot(
                                  e.key.toDouble(), e.value.savings);
                            }).toList(),
                            isCurved: true,
                            color: AppTheme.accent,
                            barWidth: 3,
                            belowBarData: BarAreaData(
                              show: true,
                              color: AppTheme.accent.withOpacity(0.1),
                            ),
                            dotData: const FlDotData(show: true),
                          ),
                        ],
                        titlesData: FlTitlesData(
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) {
                                final idx = v.toInt();
                                if (idx < 0 || idx >= data.length) {
                                  return const SizedBox();
                                }
                                return Text(
                                  data[idx].monthLabel.substring(0, 3),
                                  style: const TextStyle(fontSize: 10),
                                );
                              },
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 60,
                              getTitlesWidget: (v, _) => Text(
                                v >= 1000
                                    ? '${(v / 1000).toStringAsFixed(0)}K'
                                    : v.toStringAsFixed(0),
                                style: const TextStyle(fontSize: 10),
                              ),
                            ),
                          ),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                        ),
                        gridData: const FlGridData(show: true),
                        borderData: FlBorderData(show: false),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

class _InsightCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _InsightCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(title,
                style: const TextStyle(
                    color: AppTheme.textSecondary, fontSize: 12)),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12)),
    ]);
  }
}
