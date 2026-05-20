import 'package:mysql1/mysql1.dart' as mysql;
import 'package:postgres/postgres.dart' as pg;
import '../models/entities.dart';

class DatabaseService {
  static Future<Map<String, dynamic>> connectAndTest(ConnectionEntity conn) async {
    try {
      if (conn.type == 'MYSQL' || conn.type == 'TIDB') {
        final settings = mysql.ConnectionSettings(
          host: conn.host,
          port: conn.port,
          user: conn.username,
          password: conn.password,
          db: conn.database,
        );
        final result = await mysql.MySqlConnection.connect(settings);
        await result.close();
        return {'success': true, 'message': 'Connected to ${conn.type} successfully'};
      } else if (conn.type == 'POSTGRESQL') {
        final result = await pg.Connection.open(
          pg.Endpoint(
            host: conn.host,
            port: conn.port,
            database: conn.database,
            username: conn.username,
            password: conn.password,
          ),
          settings: _pgSettings(conn),
        );
        await result.close();
        return {'success': true, 'message': 'Connected to PostgreSQL successfully'};
      } else {
        return {'success': false, 'message': 'Unsupported: ${conn.type}'};

      }
    } catch (e) {
      return {'success': false, 'message': _clean(e)};
    }
  }

  static Future<List<SchemaNode>> loadSchema(ConnectionEntity conn) async {
    final nodes = <SchemaNode>[];
    try {
      if (conn.type == 'MYSQL' || conn.type == 'TIDB') {
        final settings = mysql.ConnectionSettings(
          host: conn.host,
          port: conn.port,
          user: conn.username,
          password: conn.password,
          db: conn.database,
        );
        final db = await mysql.MySqlConnection.connect(settings);
        try {
          var results = await db.query(
            "SELECT TABLE_NAME, TABLE_TYPE FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() ORDER BY TABLE_NAME",
          );
          for (final row in results) {
            nodes.add(SchemaNode(
              name: row[0].toString(),
              type: row[1] == 'VIEW' ? SchemaType.view : SchemaType.table,
            ));
          }

          results = await db.query(
            "SELECT ROUTINE_NAME FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA = DATABASE() AND ROUTINE_TYPE = 'FUNCTION' ORDER BY ROUTINE_NAME",
          );
          for (final row in results) {
            nodes.add(SchemaNode(name: row[0].toString(), type: SchemaType.function));
          }
        } finally {
          await db.close();
        }
      } else if (conn.type == 'POSTGRESQL') {
        final db = await pg.Connection.open(
          pg.Endpoint(
            host: conn.host,
            port: conn.port,
            database: conn.database,
            username: conn.username,
            password: conn.password,
          ),
          settings: _pgSettings(conn),
        );
        try {
          var result = await db.execute(
            "SELECT table_name, table_type FROM information_schema.tables WHERE table_schema = 'public' ORDER BY table_name",
          );
          for (final row in result) {
            final m = row.toColumnMap();
            nodes.add(SchemaNode(
              name: m['table_name'].toString(),
              type: m['table_type'] == 'VIEW' ? SchemaType.view : SchemaType.table,
            ));
          }

          result = await db.execute(
            "SELECT routine_name FROM information_schema.routines WHERE routine_schema = 'public' ORDER BY routine_name",
          );
          for (final row in result) {
            nodes.add(SchemaNode(name: row[0].toString(), type: SchemaType.function));
          }
        } finally {
          await db.close();
        }
      }
    } catch (e) {
      throw Exception('Failed to load schema: ${_clean(e)}');
    }
    return nodes;
  }

  static Future<List<Map<String, dynamic>>> executeQuery(ConnectionEntity conn, String sql) async {
    try {
      if (conn.type == 'MYSQL' || conn.type == 'TIDB') {
        final settings = mysql.ConnectionSettings(
          host: conn.host,
          port: conn.port,
          user: conn.username,
          password: conn.password,
          db: conn.database,
        );
        final db = await mysql.MySqlConnection.connect(settings);
        try {
          final results = await db.query(sql);
          return results.map((row) {
            final map = <String, dynamic>{};
            for (final field in results.fields) {
              map[field.name ?? '?'] = row.fields[field.name];
            }
            return map;
          }).toList();
        } finally {
          await db.close();
        }
      } else if (conn.type == 'POSTGRESQL') {
        final db = await pg.Connection.open(
          pg.Endpoint(
            host: conn.host,
            port: conn.port,
            database: conn.database,
            username: conn.username,
            password: conn.password,
          ),
          settings: _pgSettings(conn),
        );
        try {
          final result = await db.execute(sql);
          return result.map((row) => row.toColumnMap()).toList();
        } finally {
          await db.close();
        }
      }
      throw Exception('Unsupported: ${conn.type}');
    } catch (e) {
      throw Exception(_clean(e));
    }
  }

  static pg.ConnectionSettings _pgSettings(ConnectionEntity conn) {
    return pg.ConnectionSettings(
      timeZone: conn.timezone.isNotEmpty ? conn.timezone : null,
      sslMode: conn.useSSL ? pg.SslMode.require : pg.SslMode.disable,
    );
  }

  static String _clean(dynamic e) {
    return e.toString().replaceAll('Exception: ', '').replaceAll('MySqlException: ', '');
  }
}
