class Budget {
  final int? id;
  final int userId;
  final String? category; // null = overall monthly budget
  final double amount;
  final int month; // 1-12
  final int year;
  final DateTime createdAt;

  Budget({
    this.id,
    required this.userId,
    this.category,
    required this.amount,
    required this.month,
    required this.year,
    required this.createdAt,
  });

  bool get isOverall => category == null || category == 'Overall';

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'category': category ?? 'Overall',
        'amount': amount,
        'month': month,
        'year': year,
        'created_at': createdAt.toIso8601String(),
      };

  factory Budget.fromMap(Map<String, dynamic> m) => Budget(
        id: m['id'],
        userId: m['user_id'],
        category: m['category'] == 'Overall' ? null : m['category'],
        amount: (m['amount'] as num).toDouble(),
        month: m['month'],
        year: m['year'],
        createdAt: DateTime.parse(m['created_at']),
      );

  Budget copyWith({
    int? id,
    int? userId,
    String? category,
    double? amount,
    int? month,
    int? year,
    DateTime? createdAt,
  }) =>
      Budget(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        category: category ?? this.category,
        amount: amount ?? this.amount,
        month: month ?? this.month,
        year: year ?? this.year,
        createdAt: createdAt ?? this.createdAt,
      );
}

class BudgetStatus {
  final Budget budget;
  final double spent;
  final String categoryLabel;

  BudgetStatus({
    required this.budget,
    required this.spent,
    required this.categoryLabel,
  });

  double get remaining => budget.amount - spent;
  bool get isExceeded => spent > budget.amount;
  double get percentage => budget.amount > 0 ? (spent / budget.amount) * 100 : 0;
}
