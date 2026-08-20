import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/user.dart';
import '../models/transaction.dart';
import '../models/budget.dart';
import '../utils/constants.dart';

class DatabaseService {
  static DatabaseService? _instance;
  static Database? _database;

  DatabaseService._();

  static DatabaseService get instance {
    _instance ??= DatabaseService._();
    return _instance!;
  }

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConstants.dbName);

    return await openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        email TEXT NOT NULL UNIQUE,
        hashed_password TEXT NOT NULL,
        salt TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('income','expense')),
        amount REAL NOT NULL CHECK(amount > 0),
        category TEXT NOT NULL,
        date TEXT NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        category TEXT NOT NULL DEFAULT 'Overall',
        amount REAL NOT NULL CHECK(amount > 0),
        month INTEGER NOT NULL CHECK(month BETWEEN 1 AND 12),
        year INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
        UNIQUE(user_id, category, month, year)
      )
    ''');

    await db.execute(
        'CREATE INDEX idx_transactions_user_date ON transactions(user_id, date)');
    await db.execute(
        'CREATE INDEX idx_budgets_user_month ON budgets(user_id, month, year)');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {}

  // ─── USER OPERATIONS ────────────────────────────────────────────────────────

  Future<int> insertUser(User user) async {
    final db = await database;
    return await db.insert('users', user.toMap()..remove('id'));
  }

  Future<User?> getUserByUsername(String username) async {
    final db = await database;
    final rows = await db.query('users',
        where: 'username = ?', whereArgs: [username]);
    if (rows.isEmpty) return null;
    return User.fromMap(rows.first);
  }

  Future<User?> getUserByEmail(String email) async {
    final db = await database;
    final rows =
        await db.query('users', where: 'email = ?', whereArgs: [email]);
    if (rows.isEmpty) return null;
    return User.fromMap(rows.first);
  }

  Future<User?> getUserById(int id) async {
    final db = await database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return User.fromMap(rows.first);
  }

  // ─── TRANSACTION OPERATIONS ──────────────────────────────────────────────────

  Future<int> insertTransaction(Transaction tx) async {
    final db = await database;
    return await db.insert('transactions', tx.toMap()..remove('id'));
  }

  Future<int> updateTransaction(Transaction tx) async {
    final db = await database;
    return await db.update(
      'transactions',
      tx.toMap(),
      where: 'id = ?',
      whereArgs: [tx.id],
    );
  }

  Future<int> deleteTransaction(int id) async {
    final db = await database;
    return await db
        .delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Transaction>> getTransactions({
    required int userId,
    TransactionType? type,
    String? category,
    DateTime? startDate,
    DateTime? endDate,
    int? limit,
  }) async {
    final db = await database;
    final where = <String>['user_id = ?'];
    final args = <dynamic>[userId];

    if (type != null) {
      where.add('type = ?');
      args.add(type.name);
    }
    if (category != null) {
      where.add('category = ?');
      args.add(category);
    }
    if (startDate != null) {
      where.add('date >= ?');
      args.add(Formatters.dbDate(startDate));
    }
    if (endDate != null) {
      where.add('date <= ?');
      args.add(Formatters.dbDate(endDate));
    }

    final rows = await db.query(
      'transactions',
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'date DESC, id DESC',
      limit: limit,
    );
    return rows.map(Transaction.fromMap).toList();
  }

  Future<double> sumTransactions({
    required int userId,
    required TransactionType type,
    DateTime? startDate,
    DateTime? endDate,
    String? category,
  }) async {
    final db = await database;
    final where = <String>['user_id = ?', 'type = ?'];
    final args = <dynamic>[userId, type.name];

    if (startDate != null) {
      where.add('date >= ?');
      args.add(Formatters.dbDate(startDate));
    }
    if (endDate != null) {
      where.add('date <= ?');
      args.add(Formatters.dbDate(endDate));
    }
    if (category != null) {
      where.add('category = ?');
      args.add(category);
    }

    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total FROM transactions WHERE ${where.join(' AND ')}',
      args,
    );
    return (result.first['total'] as num).toDouble();
  }

  /// Returns monthly totals: [{month: 'yyyy-MM', income: X, expense: Y}, ...]
  Future<List<Map<String, dynamic>>> getMonthlyTotals(
      int userId, int lastNMonths) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT 
        strftime('%Y-%m', date) as month,
        SUM(CASE WHEN type='income' THEN amount ELSE 0 END) as income,
        SUM(CASE WHEN type='expense' THEN amount ELSE 0 END) as expense
      FROM transactions
      WHERE user_id = ?
        AND date >= date('now', '-$lastNMonths months')
      GROUP BY month
      ORDER BY month ASC
    ''', [userId]);
    return rows.map((r) => {
          'month': r['month'],
          'income': (r['income'] as num).toDouble(),
          'expense': (r['expense'] as num).toDouble(),
        }).toList();
  }

  /// Returns category totals for expenses in a month
  Future<List<Map<String, dynamic>>> getCategoryTotals(
      int userId, int month, int year) async {
    final db = await database;
    final monthStr =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
    final rows = await db.rawQuery('''
      SELECT category, SUM(amount) as total
      FROM transactions
      WHERE user_id = ? AND type='expense'
        AND strftime('%Y-%m', date) = ?
      GROUP BY category
      ORDER BY total DESC
    ''', [userId, monthStr]);
    return rows.map((r) => {
          'category': r['category'],
          'total': (r['total'] as num).toDouble(),
        }).toList();
  }

  /// All-time category totals for expenses
  Future<List<Map<String, dynamic>>> getAllTimeCategoryTotals(
      int userId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT category, SUM(amount) as total
      FROM transactions
      WHERE user_id = ? AND type='expense'
      GROUP BY category
      ORDER BY total DESC
    ''', [userId]);
    return rows.map((r) => {
          'category': r['category'],
          'total': (r['total'] as num).toDouble(),
        }).toList();
  }

  // ─── BUDGET OPERATIONS ───────────────────────────────────────────────────────

  Future<int> insertBudget(Budget budget) async {
    final db = await database;
    return await db.insert(
      'budgets',
      budget.toMap()..remove('id'),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateBudget(Budget budget) async {
    final db = await database;
    return await db.update(
      'budgets',
      budget.toMap(),
      where: 'id = ?',
      whereArgs: [budget.id],
    );
  }

  Future<int> deleteBudget(int id) async {
    final db = await database;
    return await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Budget>> getBudgets(int userId, int month, int year) async {
    final db = await database;
    final rows = await db.query(
      'budgets',
      where: 'user_id = ? AND month = ? AND year = ?',
      whereArgs: [userId, month, year],
      orderBy: 'category ASC',
    );
    return rows.map(Budget.fromMap).toList();
  }

  Future<Budget?> getBudgetByCategory(
      int userId, String category, int month, int year) async {
    final db = await database;
    final rows = await db.query(
      'budgets',
      where: 'user_id = ? AND category = ? AND month = ? AND year = ?',
      whereArgs: [userId, category, month, year],
    );
    if (rows.isEmpty) return null;
    return Budget.fromMap(rows.first);
  }
}
