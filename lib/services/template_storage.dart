import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/entities.dart';

class TemplateStorage {
  static final TemplateStorage _instance = TemplateStorage._internal();
  factory TemplateStorage() => _instance;
  TemplateStorage._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('templates.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE templates (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        sql TEXT NOT NULL DEFAULT ''
      )
    ''');
  }

  Future<List<SqlTemplate>> getTemplates() async {
    final db = await database;
    final maps = await db.query('templates', orderBy: 'id DESC');
    return maps.map((m) => SqlTemplate(
      id: m['id'] as int,
      name: m['name'] as String,
      sql: m['sql'] as String? ?? '',
    )).toList();
  }

  Future<int> insertTemplate(SqlTemplate tpl) async {
    final db = await database;
    return db.insert('templates', {
      'name': tpl.name,
      'sql': tpl.sql,
    });
  }

  Future<void> updateTemplate(SqlTemplate tpl) async {
    final db = await database;
    await db.update('templates', {'name': tpl.name, 'sql': tpl.sql}, where: 'id = ?', whereArgs: [tpl.id]);
  }

  Future<void> deleteTemplate(int id) async {
    final db = await database;
    await db.delete('templates', where: 'id = ?', whereArgs: [id]);
  }
}
