
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('car_care.db');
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

  Future<void> _createDB(Database db, int version) async {

    // Cars Table
    await db.execute('''
      CREATE TABLE cars (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        model TEXT,
        year INTEGER,
        plate_number TEXT,
        kilometers INTEGER DEFAULT 0
      )
    ''');

    // Workshops Table
    await db.execute('''
      CREATE TABLE workshops (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        address TEXT
      )
    ''');

    // Repairs Table
    await db.execute('''
      CREATE TABLE repairs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        car_id INTEGER NOT NULL,
        workshop_id INTEGER,
        date TEXT NOT NULL,
        description TEXT,
        labor_cost REAL DEFAULT 0,
        kilometers INTEGER,
        FOREIGN KEY (car_id) REFERENCES cars(id),
        FOREIGN KEY (workshop_id) REFERENCES workshops(id)
      )
    ''');

    // Parts Table
    await db.execute('''
      CREATE TABLE parts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price REAL NOT NULL
      )
    ''');

    // Repair Parts Table
    await db.execute('''
      CREATE TABLE repair_parts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        repair_id INTEGER NOT NULL,
        part_id INTEGER NOT NULL,
        quantity INTEGER DEFAULT 1,
        price_at_replacement REAL NOT NULL,
        FOREIGN KEY (repair_id) REFERENCES repairs(id),
        FOREIGN KEY (part_id) REFERENCES parts(id)
      )
    ''');
  }
}
