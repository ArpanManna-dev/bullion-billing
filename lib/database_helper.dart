import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {

  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('bullion.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {

    await db.execute('''
CREATE TABLE bills (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT,
  mobile TEXT,
  type TEXT,
  total_weight REAL,
  total_fine REAL,
  rate REAL,
  total_amount REAL
)
''');

    await db.execute('''
CREATE TABLE items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  bill_id INTEGER,
  weight REAL,
  purity REAL,
  fine REAL
)
''');

  }

  Future<int> insertBill(Map<String, dynamic> bill) async {
    final db = await instance.database;

    return await db.insert(
      'bills',
      bill,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getBills() async {
    final db = await instance.database;

    final result = await db.query(
      'bills',
      orderBy: 'id DESC',
    );

    return result;
  }

  Future<void> insertItem(Map<String, dynamic> item) async {

    final db = await instance.database;

    await db.insert(
      'items',
      item,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getItems(int billId) async {

    final db = await instance.database;

    final result = await db.query(
      'items',
      where: 'bill_id = ?',
      whereArgs: [billId],
    );

    return result;
  }

  Future<void> deleteBill(int billId) async {

    final db = await instance.database;

    await db.delete(
      'items',
      where: 'bill_id = ?',
      whereArgs: [billId],
    );

    await db.delete(
      'bills',
      where: 'id = ?',
      whereArgs: [billId],
    );

  }

}