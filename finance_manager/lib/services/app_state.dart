import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../models/transaction.dart';
import '../models/budget.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';
import '../services/analytics_service.dart';

class AppState extends ChangeNotifier {
  final _auth = AuthService();
  final _db = DatabaseService.instance;
  final _analytics = AnalyticsService();

  User? _user;
  bool _isLoading = true;

  // Data caches
  List<Transaction> _transactions = [];
  List<Budget> _budgets = [];
  FinancialSummary? _currentMonthSummary;
  List<MonthlyData> _monthlyTrend = [];
  List<BudgetStatus> _budgetStatuses = [];

  // Selected month for filtering
  DateTime _selectedMonth = DateTime.now();

  // Getters
  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;
  List<Transaction> get transactions => _transactions;
  List<Budget> get budgets => _budgets;
  FinancialSummary? get currentMonthSummary => _currentMonthSummary;
  List<MonthlyData> get monthlyTrend => _monthlyTrend;
  List<BudgetStatus> get budgetStatuses => _budgetStatuses;
  DateTime get selectedMonth => _selectedMonth;

  // ─── Auth ─────────────────────────────────────────────────────────────────

  Future<void> checkSession() async {
    _isLoading = true;
    notifyListeners();
    _user = await _auth.getSessionUser();
    if (_user != null) await loadAllData();
    _isLoading = false;
    notifyListeners();
  }

  Future<AuthResult> login(String usernameOrEmail, String password) async {
    final result = await _auth.login(
        usernameOrEmail: usernameOrEmail, password: password);
    if (result.success) {
      _user = result.user;
      await loadAllData();
      notifyListeners();
    }
    return result;
  }

  Future<AuthResult> register(
      String username, String email, String password) async {
    final result = await _auth.register(
        username: username, email: email, password: password);
    if (result.success) {
      _user = result.user;
      await loadAllData();
      notifyListeners();
    }
    return result;
  }

  Future<void> logout() async {
    await _auth.logout();
    _user = null;
    _transactions = [];
    _budgets = [];
    _currentMonthSummary = null;
    _monthlyTrend = [];
    _budgetStatuses = [];
    notifyListeners();
  }

  // ─── Data Loading ─────────────────────────────────────────────────────────

  Future<void> loadAllData() async {
    if (_user == null) return;
    await Future.wait([
      _loadTransactions(),
      _loadBudgets(),
      _loadSummary(),
      _loadMonthlyTrend(),
    ]);
    await _loadBudgetStatuses();
    notifyListeners();
  }

  Future<void> _loadTransactions() async {
    _transactions = await _db.getTransactions(userId: _user!.id!);
  }

  Future<void> _loadBudgets() async {
    _budgets = await _db.getBudgets(
        _user!.id!, _selectedMonth.month, _selectedMonth.year);
  }

  Future<void> _loadSummary() async {
    final now = _selectedMonth;
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 0);
    _currentMonthSummary =
        await _analytics.getSummary(_user!.id!, startDate: start, endDate: end);
  }

  Future<void> _loadMonthlyTrend() async {
    _monthlyTrend = await _analytics.getMonthlyTrend(_user!.id!, months: 6);
  }

  Future<void> _loadBudgetStatuses() async {
    final statuses = <BudgetStatus>[];
    for (final budget in _budgets) {
      double spent;
      if (budget.isOverall) {
        final start = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
        final end =
            DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0);
        spent = await _db.sumTransactions(
          userId: _user!.id!,
          type: TransactionType.expense,
          startDate: start,
          endDate: end,
        );
      } else {
        final start = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
        final end =
            DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0);
        spent = await _db.sumTransactions(
          userId: _user!.id!,
          type: TransactionType.expense,
          startDate: start,
          endDate: end,
          category: budget.category,
        );
      }
      statuses.add(BudgetStatus(
        budget: budget,
        spent: spent,
        categoryLabel: budget.category ?? 'Overall Monthly Budget',
      ));
    }
    _budgetStatuses = statuses;
  }

  // ─── CRUD Operations ──────────────────────────────────────────────────────

  Future<void> addTransaction(Transaction tx) async {
    await _db.insertTransaction(tx);
    await loadAllData();
  }

  Future<void> updateTransaction(Transaction tx) async {
    await _db.updateTransaction(tx);
    await loadAllData();
  }

  Future<void> deleteTransaction(int id) async {
    await _db.deleteTransaction(id);
    await loadAllData();
  }

  Future<void> addBudget(Budget budget) async {
    await _db.insertBudget(budget);
    await loadAllData();
  }

  Future<void> updateBudget(Budget budget) async {
    await _db.updateBudget(budget);
    await loadAllData();
  }

  Future<void> deleteBudget(int id) async {
    await _db.deleteBudget(id);
    await loadAllData();
  }

  void setSelectedMonth(DateTime month) {
    _selectedMonth = month;
    loadAllData();
  }

  // ─── Filtered helpers ─────────────────────────────────────────────────────

  List<Transaction> get incomeTransactions =>
      _transactions.where((t) => t.isIncome).toList();

  List<Transaction> get expenseTransactions =>
      _transactions.where((t) => t.isExpense).toList();

  List<Transaction> getTransactionsForMonth(DateTime month) =>
      _transactions.where((t) {
        return t.date.year == month.year && t.date.month == month.month;
      }).toList();
}
