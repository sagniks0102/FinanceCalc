import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/saved_calculation.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('calculations.db');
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
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';

    await db.execute('''
CREATE TABLE saved_calculations (
  id $idType,
  title $textType,
  type $textType,
  inputsJson $textType,
  resultSummary $textType,
  date $textType
)
''');
  }

  Future<int> insertCalculation(SavedCalculation calculation) async {
    final db = await instance.database;
    return await db.insert('saved_calculations', calculation.toMap());
  }

  Future<List<SavedCalculation>> getCalculations() async {
    final db = await instance.database;
    final result = await db.query('saved_calculations', orderBy: 'date DESC');
    return result.map((json) => SavedCalculation.fromMap(json)).toList();
  }

  Future<int> deleteCalculation(int id) async {
    final db = await instance.database;
    return await db.delete(
      'saved_calculations',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  
  Future<int> updateCalculation(SavedCalculation calculation) async {
    final db = await instance.database;
    return await db.update(
      'saved_calculations',
      calculation.toMap(),
      where: 'id = ?',
      whereArgs: [calculation.id],
    );
  }
}
