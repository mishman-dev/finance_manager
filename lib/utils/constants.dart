import 'package:intl/intl.dart';

class AppConstants {
  static const String appName = 'FinanceManager';
  static const String dbName = 'finance_manager.db';
  static const int dbVersion = 1;

  static const List<String> incomeCategories = [
    'Salary',
    'Freelance',
    'Business',
    'Investment',
    'Interest',
    'Rental',
    'Gift',
    'Other Income',
  ];

  static const List<String> expenseCategories = [
    'Food & Dining',
    'Transport',
    'Housing & Rent',
    'Utilities',
    'Healthcare',
    'Education',
    'Entertainment',
    'Shopping',
    'Clothing',
    'Personal Care',
    'Travel',
    'Subscriptions',
    'Savings & Investment',
    'Debt Payment',
    'Other Expense',
  ];

  static const List<String> months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
}

class Formatters {
  static final _currencyFormatter = NumberFormat.currency(
    symbol: 'Rs. ',
    decimalDigits: 2,
    locale: 'en_IN',
  );

  static final _dateFormatter = DateFormat('dd MMM yyyy');
  static final _monthFormatter = DateFormat('MMM yyyy');
  static final _dbDateFormatter = DateFormat('yyyy-MM-dd');

  static String currency(double amount) =>
      _currencyFormatter.format(amount);

  static String date(DateTime dt) => _dateFormatter.format(dt);
  static String monthYear(DateTime dt) => _monthFormatter.format(dt);
  static String dbDate(DateTime dt) => _dbDateFormatter.format(dt);

  static DateTime parseDate(String s) =>
      _dbDateFormatter.parse(s);

  static String percentage(double val) =>
      '${val.toStringAsFixed(1)}%';
}
