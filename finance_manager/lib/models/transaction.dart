enum TransactionType { income, expense }

class Transaction {
  final int? id;
  final int userId;
  final TransactionType type;
  final double amount;
  final String category;
  final DateTime date;
  final String? notes;
  final DateTime createdAt;

  Transaction({
    this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.category,
    required this.date,
    this.notes,
    required this.createdAt,
  });

  bool get isIncome => type == TransactionType.income;
  bool get isExpense => type == TransactionType.expense;

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'type': type.name,
        'amount': amount,
        'category': category,
        'date': date.toIso8601String().substring(0, 10),
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
      };

  factory Transaction.fromMap(Map<String, dynamic> m) => Transaction(
        id: m['id'],
        userId: m['user_id'],
        type: m['type'] == 'income'
            ? TransactionType.income
            : TransactionType.expense,
        amount: (m['amount'] as num).toDouble(),
        category: m['category'],
        date: DateTime.parse(m['date']),
        notes: m['notes'],
        createdAt: DateTime.parse(m['created_at']),
      );

  Transaction copyWith({
    int? id,
    int? userId,
    TransactionType? type,
    double? amount,
    String? category,
    DateTime? date,
    String? notes,
    DateTime? createdAt,
  }) =>
      Transaction(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        type: type ?? this.type,
        amount: amount ?? this.amount,
        category: category ?? this.category,
        date: date ?? this.date,
        notes: notes ?? this.notes,
        createdAt: createdAt ?? this.createdAt,
      );
}
