import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../models/category_model.dart';
import '../../models/subscription_model.dart';
import '../../models/transaction_model.dart';
import '../../models/udhar_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('finzy.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('expense', 'income')),
        icon_key TEXT NOT NULL,
        color_hex INTEGER NOT NULL,
        is_default INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('expense', 'income')),
        category_id INTEGER,
        payment_mode TEXT NOT NULL,
        payment_app TEXT,
        merchant_name TEXT,
        note TEXT,
        date TEXT NOT NULL,
        source TEXT DEFAULT 'manual',
        status TEXT DEFAULT 'confirmed',
        dedup_hash TEXT,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL
      )
    ''');

    await _createUdharTable(db);
    await _createSubscriptionsTable(db);
    await _seedDefaultCategories(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createUdharTable(db);
    }
    if (oldVersion < 3) {
      await _createSubscriptionsTable(db);
    }
  }

  Future<void> _createUdharTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS udhar_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        person_name TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('given', 'taken')),
        note TEXT,
        date TEXT NOT NULL,
        due_date TEXT,
        status TEXT DEFAULT 'pending' CHECK(status IN ('pending', 'settled')),
        settled_at TEXT,
        affect_balance INTEGER DEFAULT 1
      )
    ''');
  }

  Future<void> _createSubscriptionsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS subscriptions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        service_key TEXT NOT NULL,
        color_hex INTEGER NOT NULL,
        amount REAL NOT NULL,
        billing_cycle TEXT NOT NULL CHECK(billing_cycle IN ('monthly', 'quarterly', 'yearly', 'custom')),
        start_date TEXT NOT NULL,
        expiry_date TEXT NOT NULL,
        remind_days_before INTEGER DEFAULT 3,
        auto_renew INTEGER DEFAULT 1,
        payment_mode TEXT DEFAULT 'UPI',
        status TEXT DEFAULT 'active' CHECK(status IN ('active', 'paused', 'cancelled')),
        note TEXT
      )
    ''');
  }

  Future<void> _seedDefaultCategories(Database db) async {
    final defaults = [
      // Expense Categories
      {'name': 'Food & Dining', 'type': 'expense', 'icon_key': 'food', 'color_hex': 0xFFFF6B6B, 'is_default': 1},
      {'name': 'Groceries', 'type': 'expense', 'icon_key': 'groceries', 'color_hex': 0xFFFFB74D, 'is_default': 1},
      {'name': 'Travel & Fuel', 'type': 'expense', 'icon_key': 'travel', 'color_hex': 0xFF42A5F5, 'is_default': 1},
      {'name': 'Bills & Utils', 'type': 'expense', 'icon_key': 'bills', 'color_hex': 0xFF7E57C2, 'is_default': 1},
      {'name': 'Shopping', 'type': 'expense', 'icon_key': 'shopping', 'color_hex': 0xFFEC407A, 'is_default': 1},
      {'name': 'Rent & Home', 'type': 'expense', 'icon_key': 'rent', 'color_hex': 0xFF26A69A, 'is_default': 1},
      {'name': 'Health', 'type': 'expense', 'icon_key': 'health', 'color_hex': 0xFFEF5350, 'is_default': 1},
      {'name': 'Entertainment', 'type': 'expense', 'icon_key': 'entertainment', 'color_hex': 0xFF26C6DA, 'is_default': 1},
      {'name': 'Other', 'type': 'expense', 'icon_key': 'other', 'color_hex': 0xFF78909C, 'is_default': 1},

      // Income Categories
      {'name': 'Salary', 'type': 'income', 'icon_key': 'salary', 'color_hex': 0xFF2ECC71, 'is_default': 1},
      {'name': 'Freelance', 'type': 'income', 'icon_key': 'freelance', 'color_hex': 0xFF26A69A, 'is_default': 1},
      {'name': 'Business', 'type': 'income', 'icon_key': 'business', 'color_hex': 0xFF42A5F5, 'is_default': 1},
      {'name': 'Investment', 'type': 'income', 'icon_key': 'investment', 'color_hex': 0xFFAB47BC, 'is_default': 1},
      {'name': 'Refund/Bonus', 'type': 'income', 'icon_key': 'bonus', 'color_hex': 0xFFFFA726, 'is_default': 1},
      {'name': 'Other Income', 'type': 'income', 'icon_key': 'other', 'color_hex': 0xFF78909C, 'is_default': 1},
    ];

    final batch = db.batch();
    for (final cat in defaults) {
      batch.insert('categories', cat);
    }
    await batch.commit(noResult: true);
  }

  // --- CATEGORY CRUD ---
  Future<List<CategoryModel>> getCategories({String? type}) async {
    final db = await database;
    final maps = await db.query(
      'categories',
      where: type != null ? 'type = ?' : null,
      whereArgs: type != null ? [type] : null,
      orderBy: 'is_default DESC, name ASC',
    );
    return maps.map((e) => CategoryModel.fromMap(e)).toList();
  }

  Future<int> insertCategory(CategoryModel category) async {
    final db = await database;
    return await db.insert('categories', category.toMap());
  }

  Future<int> deleteCategory(int id) async {
    final db = await database;
    return await db.delete(
      'categories',
      where: 'id = ? AND is_default = 0',
      whereArgs: [id],
    );
  }

  // --- TRANSACTION CRUD ---
  Future<int> insertTransaction(TransactionModel txn) async {
    final db = await database;
    return await db.insert('transactions', txn.toMap());
  }

  Future<int> updateTransaction(TransactionModel txn) async {
    final db = await database;
    return await db.update(
      'transactions',
      txn.toMap(),
      where: 'id = ?',
      whereArgs: [txn.id],
    );
  }

  Future<int> deleteTransaction(int id) async {
    final db = await database;
    return await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<TransactionModel>> getTransactions() async {
    final db = await database;
    final maps = await db.query('transactions', orderBy: 'date DESC, id DESC');
    return maps.map((e) => TransactionModel.fromMap(e)).toList();
  }

  // --- LENDING / BORROWING CRUD ---
  Future<int> insertUdhar(UdharModel entry) async {
    final db = await database;
    return await db.insert('udhar_entries', entry.toMap());
  }

  Future<int> updateUdhar(UdharModel entry) async {
    final db = await database;
    return await db.update(
      'udhar_entries',
      entry.toMap(),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  Future<int> deleteUdhar(int id) async {
    final db = await database;
    return await db.delete('udhar_entries', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<UdharModel>> getUdharEntries() async {
    final db = await database;
    final maps = await db.query(
      'udhar_entries',
      orderBy: 'status ASC, date DESC, id DESC',
    );
    return maps.map((e) => UdharModel.fromMap(e)).toList();
  }

  // --- SUBSCRIPTIONS / OTT CRUD ---
  Future<int> insertSubscription(SubscriptionModel sub) async {
    final db = await database;
    return await db.insert('subscriptions', sub.toMap());
  }

  Future<int> updateSubscription(SubscriptionModel sub) async {
    final db = await database;
    return await db.update(
      'subscriptions',
      sub.toMap(),
      where: 'id = ?',
      whereArgs: [sub.id],
    );
  }

  Future<int> deleteSubscription(int id) async {
    final db = await database;
    return await db.delete('subscriptions', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<SubscriptionModel>> getSubscriptions() async {
    final db = await database;
    final maps = await db.query(
      'subscriptions',
      orderBy: 'status ASC, expiry_date ASC, id DESC',
    );
    return maps.map((e) => SubscriptionModel.fromMap(e)).toList();
  }

  // --- BACKUP, RESTORE & STORAGE INFO ---
  Future<String> getDatabaseFilePath() async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, 'finzy.db');
  }

  Future<Map<String, dynamic>> exportJsonMap({
    Map<String, dynamic>? profileJson,
  }) async {
    final db = await database;
    final categories = await db.query('categories', orderBy: 'id ASC');
    final transactions = await db.query(
      'transactions',
      orderBy: 'date DESC, id DESC',
    );
    final udharEntries = await db.query(
      'udhar_entries',
      orderBy: 'date DESC, id DESC',
    );
    final subscriptions = await db.query(
      'subscriptions',
      orderBy: 'expiry_date ASC, id DESC',
    );
    return {
      'app': 'Finzy',
      'schema_version': 3,
      'exported_at': DateTime.now().toIso8601String(),
      'profile': ?profileJson,
      'categories': categories,
      'transactions': transactions,
      'udhar_entries': udharEntries,
      'subscriptions': subscriptions,
    };
  }

  Future<
    ({
      int categoriesCount,
      int transactionsCount,
      int udharCount,
      int subscriptionsCount,
    })
  > restoreFromJsonMap(Map<String, dynamic> data) async {
    final rawCategories = data['categories'];
    final rawTransactions = data['transactions'];
    final rawUdhar = data['udhar_entries'];
    final rawSubscriptions = data['subscriptions'];
    if (rawCategories is! List || rawTransactions is! List) {
      throw const FormatException(
        'Invalid backup format: missing categories or transactions list.',
      );
    }

    final db = await database;
    var restoredUdharCount = 0;
    var restoredSubsCount = 0;

    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('categories');
      await txn.delete('udhar_entries');
      await txn.delete('subscriptions');

      final restoredCategoryIds = <int>{};
      for (final item in rawCategories) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);
        final insertedId = await txn.insert('categories', {
          'id': map['id'],
          'name': map['name'] as String,
          'type': map['type'] as String,
          'icon_key': map['icon_key'] as String? ?? 'other',
          'color_hex': (map['color_hex'] as num).toInt(),
          'is_default': (map['is_default'] as num?)?.toInt() ?? 0,
        });
        restoredCategoryIds.add(insertedId);
      }

      for (final item in rawTransactions) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);
        final rawCategoryId = (map['category_id'] as num?)?.toInt();
        final safeCategoryId =
            rawCategoryId != null && restoredCategoryIds.contains(rawCategoryId)
                ? rawCategoryId
                : null;
        await txn.insert('transactions', {
          'id': map['id'],
          'amount': (map['amount'] as num).toDouble(),
          'type': map['type'] as String,
          'category_id': safeCategoryId,
          'payment_mode': map['payment_mode'] as String? ?? 'UPI',
          'payment_app': map['payment_app'] as String?,
          'merchant_name': map['merchant_name'] as String?,
          'note': map['note'] as String?,
          'date': map['date'] as String,
          'source': map['source'] as String? ?? 'manual',
          'status': map['status'] as String? ?? 'confirmed',
          'dedup_hash': map['dedup_hash'] as String?,
        });
      }

      if (rawUdhar is List) {
        for (final item in rawUdhar) {
          if (item is! Map) continue;
          final map = Map<String, dynamic>.from(item);
          await txn.insert('udhar_entries', {
            'id': map['id'],
            'person_name': map['person_name'] as String,
            'amount': (map['amount'] as num).toDouble(),
            'type': map['type'] as String,
            'note': map['note'] as String?,
            'date': map['date'] as String,
            'due_date': map['due_date'] as String?,
            'status': map['status'] as String? ?? 'pending',
            'settled_at': map['settled_at'] as String?,
            'affect_balance': (map['affect_balance'] as num?)?.toInt() ?? 1,
          });
          restoredUdharCount++;
        }
      }

      if (rawSubscriptions is List) {
        for (final item in rawSubscriptions) {
          if (item is! Map) continue;
          final map = Map<String, dynamic>.from(item);
          await txn.insert('subscriptions', {
            'id': map['id'],
            'name': map['name'] as String,
            'service_key': map['service_key'] as String? ?? 'custom',
            'color_hex': (map['color_hex'] as num).toInt(),
            'amount': (map['amount'] as num).toDouble(),
            'billing_cycle': map['billing_cycle'] as String? ?? 'monthly',
            'start_date': map['start_date'] as String,
            'expiry_date': map['expiry_date'] as String,
            'remind_days_before':
                (map['remind_days_before'] as num?)?.toInt() ?? 3,
            'auto_renew': (map['auto_renew'] as num?)?.toInt() ?? 1,
            'payment_mode': map['payment_mode'] as String? ?? 'UPI',
            'status': map['status'] as String? ?? 'active',
            'note': map['note'] as String?,
          });
          restoredSubsCount++;
        }
      }
    });

    return (
      categoriesCount: rawCategories.length,
      transactionsCount: rawTransactions.length,
      udharCount: restoredUdharCount,
      subscriptionsCount: restoredSubsCount,
    );
  }

  Future<void> closeDatabase() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _database = null;
  }
}
