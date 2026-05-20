class ConnectionEntity {
  final int id;
  final String name;
  final String type; // MYSQL, POSTGRESQL, SQLSERVER, TIDB
  final String host;
  final int port;
  final String database;
  final String username;
  final String password;
  final bool useSSL;
  final String charset;
  final String timezone;

  ConnectionEntity({
    this.id = 0,
    required this.name,
    required this.type,
    required this.host,
    required this.port,
    required this.database,
    required this.username,
    required this.password,
    this.useSSL = false,
    this.charset = 'UTF-8',
    this.timezone = '',
  });
}

class SqlTab {
  final String id;
  String title;
  String sql;
  bool isDirty;
  int? selectedRow;

  SqlTab({
    required this.id,
    required this.title,
    this.sql = '',
    this.isDirty = false,
    this.selectedRow,
  });
}

class SqlTemplate {
  final int id;
  String name;
  String sql;

  SqlTemplate({
    this.id = 0,
    required this.name,
    this.sql = '',
  });
}

enum SchemaType { table, view, function }

class SchemaNode {
  final String name;
  final SchemaType type;
  final List<SchemaNode> children;

  SchemaNode({
    required this.name,
    required this.type,
    this.children = const [],
  });
}
