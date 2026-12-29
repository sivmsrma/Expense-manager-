import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._();
  static Database? _database;

  DatabaseService._();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('finzy.db');
    return _database!;
  }

  Future<String> getDatabaseFilePath() async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, 'finzy.db');
  }

  Future<void> closeDatabase() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _database = null;
  }

  Future<Database> _initDB(String filePath) async {
    final path = join(await getDatabasesPath(), filePath);
    return openDatabase(
      path,
      version: 6,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        await db.rawQuery('PRAGMA journal_mode = WAL');
        await db.execute('PRAGMA synchronous = NORMAL');
        await db.execute('PRAGMA temp_store = MEMORY');
        await db.execute('PRAGMA cache_size = -4000');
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

    await _createAccountsTable(db);
    await _createTagsTable(db);
    await _createBudgetsTable(db);
    await _createGoalsTable(db);
    await _createTemplatesTable(db);

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('expense', 'income')),
        category_id INTEGER,
        payment_mode TEXT NOT NULL,
        account_id INTEGER,
        tag_id INTEGER,
        receipt_path TEXT,
        warranty_expiry TEXT,
        payment_app TEXT,
        merchant_name TEXT,
        note TEXT,
        date TEXT NOT NULL,
        source TEXT DEFAULT 'manual',
        status TEXT DEFAULT 'confirmed',
        dedup_hash TEXT,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL,
        FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE SET NULL,
        FOREIGN KEY (tag_id) REFERENCES tags(id) ON DELETE SET NULL
      )
    ''');

    await _createUdharTable(db);
    await _createSubscriptionsTable(db);
    await _createVouchersTable(db);
    await _createNotificationLogsTable(db);
    await _createSecurityEventsTable(db);
    await _createIndexes(db);
    await _seedDefaultCategories(db);
    await _seedDefaultAccounts(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createUdharTable(db);
    }
    if (oldVersion < 3) {
      await _createSubscriptionsTable(db);
    }
    if (oldVersion < 4) {
      await _createAccountsTable(db);
      await _createTagsTable(db);
      await _createBudgetsTable(db);
      await _createGoalsTable(db);
      await _createTemplatesTable(db);

      await _addColumnIfMissing(db, 'transactions', 'account_id INTEGER');
      await _addColumnIfMissing(db, 'transactions', 'tag_id INTEGER');
      await _addColumnIfMissing(db, 'transactions', 'receipt_path TEXT');
      await _addColumnIfMissing(db, 'transactions', 'warranty_expiry TEXT');
      await _addColumnIfMissing(
        db,
        'subscriptions',
        "entry_kind TEXT DEFAULT 'subscription'",
      );

      await _createIndexes(db);
      await _seedDefaultAccounts(db);
    }
    if (oldVersion < 5) {
      await _createVouchersTable(db);
      await _createNotificationLogsTable(db);
      await _createIndexes(db);
      await _seedDefaultAccounts(db);
    }
    if (oldVersion < 6) {
      await _createSecurityEventsTable(db);
      await _createIndexes(db);
    }
  }

  Future<void> _addColumnIfMissing(
    Database db,
    String table,
    String columnDef,
  ) async {
    final columnName = columnDef.split(' ').first;
    final info = await db.rawQuery('PRAGMA table_info($table)');
    final exists = info.any((row) => row['name'] == columnName);
    if (!exists) {
      await db.execute('ALTER TABLE $table ADD COLUMN $columnDef');
    }
  }

  Future<void> _createAccountsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('bank', 'cash', 'card', 'upi')),
        initial_balance REAL DEFAULT 0,
        color_hex INTEGER NOT NULL,
        icon_key TEXT NOT NULL,
        is_default INTEGER DEFAULT 0
      )
    ''');
  }

  Future<void> _createTagsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tags (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        color_hex INTEGER NOT NULL,
        is_archived INTEGER DEFAULT 0
      )
    ''');
  }

  Future<void> _createBudgetsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL UNIQUE,
        monthly_limit REAL NOT NULL,
        alert_at_percent INTEGER DEFAULT 80,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _createGoalsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS savings_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        target_amount REAL NOT NULL,
        saved_amount REAL DEFAULT 0,
        target_date TEXT,
        color_hex INTEGER NOT NULL,
        icon_key TEXT DEFAULT 'savings',
        status TEXT DEFAULT 'active' CHECK(status IN ('active', 'completed'))
      )
    ''');
  }

  Future<void> _createTemplatesTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS quick_templates (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT DEFAULT 'expense',
        category_id INTEGER,
        payment_mode TEXT DEFAULT 'UPI',
        account_id INTEGER,
        icon_key TEXT DEFAULT 'coffee',
        color_hex INTEGER NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL,
        FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE SET NULL
      )
    ''');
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
        entry_kind TEXT DEFAULT 'subscription',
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

  Future<void> _createVouchersTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS vouchers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        brand TEXT NOT NULL,
        code TEXT,
        value_amount REAL,
        discount_label TEXT,
        category TEXT DEFAULT 'Gift Card',
        expiry_date TEXT NOT NULL,
        status TEXT DEFAULT 'active' CHECK(status IN ('active', 'redeemed', 'expired')),
        remind_days_before INTEGER DEFAULT 3,
        color_hex INTEGER NOT NULL,
        note TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createNotificationLogsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notification_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        topic_key TEXT NOT NULL,
        day_key TEXT NOT NULL,
        count INTEGER NOT NULL DEFAULT 0,
        UNIQUE(topic_key, day_key)
      )
    ''');
  }

  Future<void> _createSecurityEventsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS security_events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        source TEXT NOT NULL CHECK(source IN ('app_lock', 'device_lock')),
        attempt_count INTEGER NOT NULL DEFAULT 5,
        photo_path TEXT,
        note TEXT,
        captured_at TEXT NOT NULL,
        acknowledged INTEGER DEFAULT 0
      )
    ''');
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_txn_date ON transactions(date DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_txn_type_date ON transactions(type, date DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_txn_cat_date ON transactions(category_id, date DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_txn_account ON transactions(account_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_txn_tag ON transactions(tag_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_udhar_status ON udhar_entries(status, date DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_sub_status_expiry ON subscriptions(status, expiry_date ASC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_goals_status ON savings_goals(status)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_vouchers_status_expiry ON vouchers(status, expiry_date ASC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_security_events_captured ON security_events(captured_at DESC)',
    );
  }

  Future<void> _seedDefaultCategories(Database db) async {
    final defaults = [
      {'name': 'Food & Dining', 'type': 'expense', 'icon_key': 'food', 'color_hex': 0xFFFF6B6B, 'is_default': 1},
      {'name': 'Groceries', 'type': 'expense', 'icon_key': 'groceries', 'color_hex': 0xFFFFB74D, 'is_default': 1},
      {'name': 'Travel & Fuel', 'type': 'expense', 'icon_key': 'travel', 'color_hex': 0xFF42A5F5, 'is_default': 1},
      {'name': 'Bills & Utils', 'type': 'expense', 'icon_key': 'bills', 'color_hex': 0xFF7E57C2, 'is_default': 1},
      {'name': 'Shopping', 'type': 'expense', 'icon_key': 'shopping', 'color_hex': 0xFFEC407A, 'is_default': 1},
      {'name': 'Rent & Home', 'type': 'expense', 'icon_key': 'rent', 'color_hex': 0xFF26A69A, 'is_default': 1},
      {'name': 'Health', 'type': 'expense', 'icon_key': 'health', 'color_hex': 0xFFEF5350, 'is_default': 1},
      {'name': 'Entertainment', 'type': 'expense', 'icon_key': 'entertainment', 'color_hex': 0xFF26C6DA, 'is_default': 1},
      {'name': 'Other', 'type': 'expense', 'icon_key': 'other', 'color_hex': 0xFF78909C, 'is_default': 1},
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

  Future<void> _seedDefaultAccounts(Database db) async {
    final existing = await db.query('accounts', columns: ['type']);
    final existingTypes = existing
        .map((row) => row['type'] as String?)
        .whereType<String>()
        .toSet();

    final defaults = [
      {'name': 'Cash in Hand', 'type': 'cash', 'initial_balance': 0.0, 'color_hex': 0xFF2ECC71, 'icon_key': 'cash', 'is_default': 1},
      {'name': 'Bank Account', 'type': 'bank', 'initial_balance': 0.0, 'color_hex': 0xFF42A5F5, 'icon_key': 'bank', 'is_default': 1},
      {'name': 'UPI Wallet', 'type': 'upi', 'initial_balance': 0.0, 'color_hex': 0xFF9B51E0, 'icon_key': 'upi', 'is_default': 1},
      {'name': 'Credit Card', 'type': 'card', 'initial_balance': 0.0, 'color_hex': 0xFFFF6B6B, 'icon_key': 'card', 'is_default': 1},
    ];
    final batch = db.batch();
    var hasInsert = false;
    for (final acc in defaults) {
      if (!existingTypes.contains(acc['type'])) {
        batch.insert('accounts', acc);
        hasInsert = true;
      }
    }
    if (hasInsert) {
      await batch.commit(noResult: true);
    }
  }
}
