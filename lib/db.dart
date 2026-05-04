import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:intl/intl.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  // ===== Initial stock methods (keep yours) =====
  static Future<void> setInitialStock(List<Map<String, dynamic>> stockItems) async {
    final db = await DatabaseHelper().database;
    await db.delete('initial_stock');
    for (var item in stockItems) {
      await db.insert('initial_stock', {
        'item': item['item'],
        'unit_price': item['unit_price'],
        'quantity': item['quantity'],
        'total': item['total'],
      });
    }
  }

  static Future<List<Map<String, dynamic>>> getInitialStock() async {
    final db = await DatabaseHelper().database;
    return await db.query('initial_stock', orderBy: 'item');
  }

  static Future<double> getInitialStockTotal() async {
    final db = await DatabaseHelper().database;
    final result = await db.rawQuery('SELECT SUM(total) as total FROM initial_stock');
    return result.isNotEmpty ? (result.first['total'] as num?)?.toDouble() ?? 0.0 : 0.0;
  }

  // ===== Khazina (keep yours) =====
  static Future<double> getDisponibilite() async {
    final db = await DatabaseHelper().database;
    final result = await db.query('khazina', where: 'id = ?', whereArgs: [1]);
    if (result.isNotEmpty) {
      return (result.first['amount'] as num).toDouble();
    }
    return 1500.0;
  }

  static Future<void> updateDisponibilite(double delta, String type) async {
    final db = await DatabaseHelper().database;
    final current = await getDisponibilite();
    final newBalance = current + delta;

    await db.insert(
      'khazina',
      {
        'id': 1,
        'amount': newBalance,
        'type': type,
        'date': DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ===== NEW: app settings (for last result date, last inventory date) =====
  static Future<void> setSetting(String key, String value) async {
    final db = await DatabaseHelper().database;
    await db.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<String?> getSetting(String key) async {
    final db = await DatabaseHelper().database;
    final res = await db.query('app_settings', where: 'key = ?', whereArgs: [key], limit: 1);
    if (res.isEmpty) return null;
    return res.first['value'] as String?;
  }

  static Future<void> setLastResultDate(DateTime date) async {
    await setSetting('last_result_date', DateFormat('yyyy-MM-dd').format(date));
  }

  static Future<DateTime?> getLastResultDate() async {
    final s = await getSetting('last_result_date');
    if (s == null || s.isEmpty) return null;
    return DateTime.tryParse(s);
  }

  static Future<void> setLastInventoryDate(DateTime date) async {
    await setSetting('last_inventory_date', DateFormat('yyyy-MM-dd').format(date));
  }

  static Future<DateTime?> getLastInventoryDate() async {
    final s = await getSetting('last_inventory_date');
    if (s == null || s.isEmpty) return null;
    return DateTime.tryParse(s);
  }

  // ===== Database open =====
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDb();
    return _database!;
  }

  Future<Database> _initDb() async {
    String path = join(await getDatabasesPath(), 'accounting_app.db');
    return await openDatabase(
      path,
      version: 4, // <-- bump version
      onCreate: _onCreate,
      onUpgrade: _onMigrate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createTables(db);
    await _insertInitialKhazina(db);
  }

  Future<void> _onMigrate(Database db, int oldVersion, int newVersion) async {
    // keep any of your previous migration logic here (ALTER TABLE etc.)
    // then ensure settings table exists:
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS app_settings(
          key TEXT PRIMARY KEY,
          value TEXT
        )
      ''');
    }

    // also ensure all tables exist (safe)
    await _createTables(db);
    await _insertInitialKhazina(db);
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchases(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT,
        item TEXT,
        unit_price REAL,
        quantity REAL,
        total REAL,
        is_category INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sales(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT,
        item TEXT,
        unit_price REAL,
        quantity REAL,
        total REAL,
        is_category INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS stock(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT,
        item TEXT,
        unit_price REAL,
        quantity REAL,
        total REAL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS initial_stock(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item TEXT,
        unit_price REAL,
        quantity REAL,
        total REAL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS khazina(
        id INTEGER PRIMARY KEY CHECK (id = 1),
        amount REAL,
        type TEXT,
        date TEXT
      )
    ''');

    // NEW: settings table (also onCreate path)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings(
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');
  }

  Future<void> _insertInitialKhazina(Database db) async {
    await db.insert(
      'khazina',
      {
        'id': 1,
        'amount': 1927.0,
        'type': 'initial',
        'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
