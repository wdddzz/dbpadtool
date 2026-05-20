import 'package:flutter/material.dart';
import '../models/entities.dart';
import 'connection_storage.dart';
import 'database_service.dart';
import 'template_storage.dart';

class AppState extends ChangeNotifier {
  final List<ConnectionEntity> _connections = [];
  final Map<int, List<SqlTab>> _tabsByConn = {};
  final Map<int, List<SchemaNode>> _schemaCache = {};
  final Map<int, bool> _connExpanded = {};
  final Map<String, bool> _folderExpanded = {};
  final Map<String, List<Map<String, dynamic>>> _results = {};
  final Map<String, List<String>> _resultColumns = {};

  final List<SqlTemplate> _templates = [];

  ConnectionEntity? _activeConnection;
  SqlTab? _activeTab;
  bool _isLoading = false;
  String? _error;

  List<ConnectionEntity> get connections => List.unmodifiable(_connections);
  List<SqlTemplate> get templates => List.unmodifiable(_templates);
  Map<int, List<SqlTab>> get tabsByConn => _tabsByConn;
  Map<int, List<SchemaNode>> get schemaCache => _schemaCache;
  Map<int, bool> get connExpanded => _connExpanded;
  Map<String, bool> get folderExpanded => _folderExpanded;
  ConnectionEntity? get activeConnection => _activeConnection;
  SqlTab? get activeTab => _activeTab;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<Map<String, dynamic>>? getResults(String tabId) => _results[tabId];
  List<String>? getResultColumns(String tabId) => _resultColumns[tabId];

  Future<void> init() async {
    _connections.clear();
    _connections.addAll(await ConnectionStorage().getConnections());
    _templates.clear();
    _templates.addAll(await TemplateStorage().getTemplates());

    // Restore tabs for each connection
    for (final conn in _connections) {
      final tabs = await ConnectionStorage().getTabs(conn.id);
      if (tabs.isNotEmpty) {
        _tabsByConn[conn.id] = tabs;
      }
    }

    // Select first tab if any
    if (_activeTab == null && _connections.isNotEmpty) {
      _activeConnection = _connections.first;
      final tabs = _tabsByConn[_activeConnection!.id];
      if (tabs != null && tabs.isNotEmpty) {
        _activeTab = tabs.first;
      }
    }

    notifyListeners();
  }

  Future<void> addConnection(ConnectionEntity conn) async {
    final id = await ConnectionStorage().insertConnection(conn);
    final newConn = ConnectionEntity(
      id: id,
      name: conn.name,
      type: conn.type,
      host: conn.host,
      port: conn.port,
      database: conn.database,
      username: conn.username,
      password: conn.password,
      useSSL: conn.useSSL,
      charset: conn.charset,
      timezone: conn.timezone,
    );
    _connections.add(newConn);
    final newTab = SqlTab(id: DateTime.now().toIso8601String(), title: 'Query 1');
    _tabsByConn[newConn.id] = [newTab];
    _connExpanded[newConn.id] = true;
    notifyListeners();
    ConnectionStorage().saveTab(newConn.id, newTab);
  }

  Future<void> updateConnection(ConnectionEntity conn) async {
    await ConnectionStorage().updateConnection(conn);
    final idx = _connections.indexWhere((c) => c.id == conn.id);
    if (idx >= 0) {
      _connections[idx] = conn;
      // Clear cached schema so it reloads
      _schemaCache.remove(conn.id);
      if (_activeConnection?.id == conn.id) {
        _activeConnection = conn;
      }
    }
    notifyListeners();
  }

  Future<void> deleteConnection(int id) async {
    await ConnectionStorage().deleteConnection(id);
    _connections.removeWhere((c) => c.id == id);
    _tabsByConn.remove(id);
    _schemaCache.remove(id);
    _connExpanded.remove(id);
    _folderExpanded.removeWhere((k, _) => k.endsWith('_$id'));
    if (_activeConnection?.id == id) {
      _activeConnection = null;
      _activeTab = null;
    }
    notifyListeners();
  }

  void toggleConnection(int id) {
    _connExpanded[id] = !(_connExpanded[id] ?? false);
    notifyListeners();
  }

  void toggleFolder(String key) {
    _folderExpanded[key] = !(_folderExpanded[key] ?? false);
    notifyListeners();
  }

  void addTab(int connId) {
    final tabs = _tabsByConn[connId] ?? [];
    final newTab = SqlTab(
      id: DateTime.now().toIso8601String(),
      title: 'Query ${tabs.length + 1}',
    );
    tabs.add(newTab);
    _tabsByConn[connId] = tabs;
    _folderExpanded['query_$connId'] = true;
    _activeConnection = _connections.firstWhere((c) => c.id == connId);
    _activeTab = newTab;
    notifyListeners();
    ConnectionStorage().saveTab(connId, newTab);
  }

  void selectTab(int connId, SqlTab tab) {
    _activeConnection = _connections.firstWhere((c) => c.id == connId);
    _activeTab = tab;
    notifyListeners();
  }

  void closeTab(int connId, SqlTab tab) {
    final tabs = _tabsByConn[connId];
    if (tabs != null && tabs.length > 1) {
      tabs.remove(tab);
      _results.remove(tab.id);
      _resultColumns.remove(tab.id);
      if (_activeTab?.id == tab.id) {
        _activeTab = tabs.first;
      }
      notifyListeners();
      ConnectionStorage().deleteTab(tab.id);
    }
  }

  void renameTab(SqlTab tab, String newName) {
    tab.title = newName;
    notifyListeners();
  }

  void updateTabSql(SqlTab tab, String sql) {
    tab.sql = sql;
    tab.isDirty = true;
    // Don't notify for every keystroke - let the SQL editor handle its own state
  }

  int _sqlRefreshCounter = 0;
  int get sqlRefreshCounter => _sqlRefreshCounter;

  /// Called when result table wants to push SQL into the editor.
  /// This forces the SQL editor to reload its TextEditingController.
  void setEditorSql(SqlTab tab, String sql) {
    tab.sql = sql;
    tab.isDirty = true;
    _sqlRefreshCounter++;
    notifyListeners();
  }

  void selectRow(SqlTab tab, int? index) {
    if (tab.selectedRow == index) return; // skip redundant updates
    tab.selectedRow = index;
    notifyListeners();
  }

  Future<void> addTemplate(String name, String sql) async {
    final tpl = SqlTemplate(name: name, sql: sql);
    final id = await TemplateStorage().insertTemplate(tpl);
    _templates.insert(0, SqlTemplate(id: id, name: name, sql: sql));
    notifyListeners();
  }

  Future<void> deleteTemplate(int id) async {
    await TemplateStorage().deleteTemplate(id);
    _templates.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  void loadTemplate(SqlTemplate tpl) {
    // If no active tab, create one on the first connection
    if (_activeTab == null) {
      if (_connections.isEmpty) return;
      final connId = _connections.first.id;
      addTab(connId);
    }
    setEditorSql(_activeTab!, tpl.sql);
  }

  Future<void> loadSchema(int connId) async {
    final conn = _connections.firstWhere((c) => c.id == connId);
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final schema = await DatabaseService.loadSchema(conn);
      _schemaCache[connId] = schema;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> executeQuery(String sql) async {
    if (_activeConnection == null) throw Exception('No active connection');
    if (_activeTab == null) throw Exception('No active tab');
    _isLoading = true;
    _error = null;
    _activeTab!.selectedRow = null;
    // Persist SQL
    _activeTab!.sql = sql;
    ConnectionStorage().saveTab(_activeConnection!.id, _activeTab!);
    notifyListeners();

    try {
      final results = await DatabaseService.executeQuery(_activeConnection!, sql);
      final columns = results.isNotEmpty ? results.first.keys.toList() : <String>[];
      _results[_activeTab!.id] = results;
      _resultColumns[_activeTab!.id] = columns;
    } catch (e) {
      _error = e.toString();
      _results.remove(_activeTab!.id);
      _resultColumns.remove(_activeTab!.id);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
