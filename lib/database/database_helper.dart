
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
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future<void> _createDB(Database db, int version) async {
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

    await db.execute('''
      CREATE TABLE workshops (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        address TEXT
      )
    ''');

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

    await db.execute('''
      CREATE TABLE parts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price REAL NOT NULL
      )
    ''');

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

  // INSERT
  Future<int> insert(
    String table,
    Map<String, dynamic> data,
  ) async {
    final db = await database;
    return await db.insert(table, data);
  }

  // QUERY
  Future<List<Map<String, dynamic>>> query(
    String table, {
    String? orderBy,
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await database;

    return await db.query(
      table,
      orderBy: orderBy,
      where: where,
      whereArgs: whereArgs,
    );
  }

  // UPDATE
  Future<int> update(
    String table,
    Map<String, dynamic> data, {
    required String where,
    required List<Object?> whereArgs,
  }) async {
    final db = await database;

    return await db.update(
      table,
      data,
      where: where,
      whereArgs: whereArgs,
    );
  }

  // DELETE
  Future<int> delete(
    String table, {
    required String where,
    required List<Object?> whereArgs,
  }) async {
    final db = await database;

    return await db.delete(
      table,
      where: where,
      whereArgs: whereArgs,
    );
  }

  // SEARCH CARS
  Future<List<Map<String, dynamic>>> searchCars(String value) async {
    final db = await database;

    return await db.query(
      'cars',
      where: 'name LIKE ? OR plate_number LIKE ?',
      whereArgs: ['%$value%', '%$value%'],
      orderBy: 'id DESC',
    );
  }  // RAW SQL
  Future<List<Map<String, dynamic>>> raw(
    String sql, [
    List<Object?>? args,
  ]) async {
    final db = await database;
    return await db.rawQuery(sql, args);
  }

  // حذف صيانة مع القطع بتاعتها
  Future<void> deleteRepair(int id) async {
    final db = await database;
    await db.transaction((t) async {
      await t.delete('repair_parts', where: 'repair_id = ?', whereArgs: [id]);
      await t.delete('repairs', where: 'id = ?', whereArgs: [id]);
    });
  }

  // حذف عربية مع كل صياناتها
  Future<void> deleteCar(int id) async {
    final db = await database;
    await db.transaction((t) async {
      await t.rawDelete(
        'DELETE FROM repair_parts WHERE repair_id IN (SELECT id FROM repairs WHERE car_id = ?)',
        [id],
      );
      await t.delete('repairs', where: 'car_id = ?', whereArgs: [id]);
      await t.delete('cars', where: 'id = ?', whereArgs: [id]);
    });
  }

  // حذف ورشة (الصيانات تفضل بدون ورشة)
  Future<void> deleteWorkshop(int id) async {
    final db = await database;
    await db.transaction((t) async {
      await t.update(
        'repairs',
        {'workshop_id': null},
        where: 'workshop_id = ?',
        whereArgs: [id],
      );
      await t.delete('workshops', where: 'id = ?', whereArgs: [id]);
    });
  }

  // يرفع عداد العربية لو العداد الجديد أكبر
  Future<void> raiseCarKilometers(int carId, int km) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE cars SET kilometers = MAX(IFNULL(kilometers, 0), ?) WHERE id = ?',
      [km, carId],
    );
  }
}

