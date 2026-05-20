import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/entities.dart';

class ConnectionStorage {
  static final ConnectionStorage _instance = ConnectionStorage._internal();
  factory ConnectionStorage() => _instance;
  ConnectionStorage._internal();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('connections.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return openDatabase(path, version: 2, onCreate: _createDB, onUpgrade: _upgradeDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE connections (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        host TEXT NOT NULL,
        port INTEGER NOT NULL,
        database TEXT NOT NULL,
        username TEXT NOT NULL,
        password TEXT NOT NULL,
        useSSL INTEGER DEFAULT 0,
        charset TEXT DEFAULT 'UTF-8',
        timezone TEXT DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE tabs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tab_id TEXT NOT NULL,
        conn_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        sql_text TEXT DEFAULT '',
        FOREIGN KEY (conn_id) REFERENCES connections(id) ON DELETE CASCADE
      )
    ''');
  }

  Future _upgradeDB(Database db, int oldV, int newV) async {
    if (oldV < 2) {
      await db.execute('''
        CREATE TABLE tabs (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          tab_id TEXT NOT NULL,
          conn_id INTEGER NOT NULL,
          title TEXT NOT NULL,
          sql_text TEXT DEFAULT '',
          FOREIGN KEY (conn_id) REFERENCES connections(id) ON DELETE CASCADE
        )
      ''');
    }
  }

  Future<List<ConnectionEntity>> getConnections() async {
    final db = await database;
    final maps = await db.query('connections', orderBy: 'id DESC');
    return List.generate(maps.length, (i) {
      return ConnectionEntity(
        id: maps[i]['id'] as int,
        name: maps[i]['name'] as String,
        type: maps[i]['type'] as String,
        host: maps[i]['host'] as String,
        port: maps[i]['port'] as int,
        database: maps[i]['database'] as String,
        username: maps[i]['username'] as String,
        password: maps[i]['password'] as String,
        useSSL: (maps[i]['useSSL'] as int) == 1,
        charset: maps[i]['charset'] as String? ?? 'UTF-8',
        timezone: maps[i]['timezone'] as String? ?? '',
      );
    });
  }

  Future<int> insertConnection(ConnectionEntity conn) async {
    final db = await database;
    return db.insert('connections', {
      'name': conn.name,
      'type': conn.type,
      'host': conn.host,
      'port': conn.port,
      'database': conn.database,
      'username': conn.username,
      'password': conn.password,
      'useSSL': conn.useSSL ? 1 : 0,
      'charset': conn.charset,
      'timezone': conn.timezone,
    });
  }

  Future<int> updateConnection(ConnectionEntity conn) async {
    final db = await database;
    return db.update(
      'connections',
      {
        'name': conn.name,
        'type': conn.type,
        'host': conn.host,
        'port': conn.port,
        'database': conn.database,
        'username': conn.username,
        'password': conn.password,
        'useSSL': conn.useSSL ? 1 : 0,
        'charset': conn.charset,
        'timezone': conn.timezone,
      },
      where: 'id = ?',
      whereArgs: [conn.id],
    );
  }

  Future<int> deleteConnection(int id) async {
    final db = await database;
    await db.delete('tabs', where: 'conn_id = ?', whereArgs: [id]);
    return db.delete('connections', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<SqlTab>> getTabs(int connId) async {
    final db = await database;
    final maps = await db.query('tabs', where: 'conn_id = ?', whereArgs: [connId], orderBy: 'id ASC');
    return maps.map((m) => SqlTab(
      id: m['tab_id'] as String,
      title: m['title'] as String,
      sql: (m['sql_text'] as String?) ?? '',
    )).toList();
  }

  Future<void> saveTab(int connId, SqlTab tab) async {
    final db = await database;
    await db.insert('tabs', {
      'tab_id': tab.id,
      'conn_id': connId,
      'title': tab.title,
      'sql_text': tab.sql,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteTab(String tabId) async {
    final db = await database;
    await db.delete('tabs', where: 'tab_id = ?', whereArgs: [tabId]);
  }
}
