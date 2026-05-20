import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import '../models/entities.dart';
import '../services/app_state.dart';
import 'result_table.dart';

class SqlEditor extends StatefulWidget {
  const SqlEditor({super.key});

  @override
  State<SqlEditor> createState() => _SqlEditorState();
}

class _SqlEditorState extends State<SqlEditor> {
  TextEditingController? _controller;
  String? _lastTabId;
  int _lastRefreshCounter = -1;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final activeTab = appState.activeTab;

    if (activeTab == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.code, size: 48, color: Colors.grey),
            SizedBox(height: 8),
            Text('No query tab selected', style: TextStyle(color: Colors.grey, fontSize: 16)),
            SizedBox(height: 4),
            Text('Add a connection, then tap a query tab', style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      );
    }

    final refreshCounter = appState.sqlRefreshCounter;

    if (_lastTabId != activeTab.id || _lastRefreshCounter != refreshCounter) {
      _lastTabId = activeTab.id;
      _lastRefreshCounter = refreshCounter;
      _controller?.dispose();
      _controller = TextEditingController(text: activeTab.sql);
    }

    final error = appState.error;
    final selectedRow = activeTab.selectedRow;
    final conn = appState.activeConnection;

    return Column(
      children: [
        // Tab bar
        Container(
          height: 32,
          color: Theme.of(context).colorScheme.surfaceContainerHigh,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (conn != null)
                  for (final t in (appState.tabsByConn[conn.id] ?? []))
                    _tabChip(context, t, conn.id, appState),
              ],
            ),
          ),
        ),
        Container(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
        // SQL input area
        Expanded(
          flex: 3,
          child: Container(
            margin: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
              borderRadius: BorderRadius.circular(4),
            ),
            child: TextField(
              controller: _controller,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              onChanged: (v) => appState.updateTabSql(activeTab, v),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(12),
                hintText: 'Enter SQL here...',
                hintStyle: TextStyle(color: Colors.grey),
              ),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
            ),
          ),
        ),
        // Toolbar
        Container(
          height: 36,
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                _btn(context, 'Run', Icons.play_arrow, appState.isLoading ? null : () => _run(appState)),
                if (appState.isLoading) const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 8),
                _btn(context, 'Save Tpl', Icons.bookmark_add, () => _saveTpl(context)),
                if (selectedRow != null) ...[
                  const SizedBox(width: 8),
                  _btn(context, 'Copy INSERT', Icons.content_paste, () => _genInsert(appState, activeTab)),
                  const SizedBox(width: 4),
                  _btn(context, 'Edit Row', Icons.edit, () => _genUpdate(appState, activeTab)),
                  const SizedBox(width: 4),
                  _btn(context, 'Delete Row', Icons.delete_outline, () => _genDelete(appState, activeTab)),
                ],
                if (error != null) ...[
                  const SizedBox(width: 8),
                  Flexible(child: Text(error, style: const TextStyle(color: Colors.red, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
              ],
            ),
          ),
        ),
        Container(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
        // Result table
        Expanded(
          flex: 4,
          child: ResultTable(tab: activeTab),
        ),
      ],
    );
  }

  Widget _tabChip(BuildContext context, SqlTab tab, int connId, AppState s) {
    final sel = s.activeTab?.id == tab.id;
    return GestureDetector(
      onTap: () => s.selectTab(connId, tab),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(width: 2, color: sel ? Theme.of(context).colorScheme.primary : Colors.transparent)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tab.title, style: TextStyle(fontSize: 11, color: sel ? Theme.of(context).colorScheme.primary : Colors.grey.shade700)),
            if (s.tabsByConn[connId]?.length != null && s.tabsByConn[connId]!.length > 1) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => s.closeTab(connId, tab),
                child: const Icon(Icons.close, size: 10, color: Colors.grey),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _btn(BuildContext context, String label, IconData icon, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: onTap != null ? Theme.of(context).colorScheme.primary : Colors.grey),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 10, color: onTap != null ? Theme.of(context).colorScheme.primary : Colors.grey)),
          ],
        ),
      ),
    );
  }

  void _run(AppState s) {
    final sql = _controller?.text ?? '';
    if (sql.trim().isEmpty) return;
    s.executeQuery(sql);
  }

  void _saveTpl(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save as Template'),
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Name', hintText: 'My query')),
        actions: [
          TextButton(onPressed: () { ctrl.dispose(); Navigator.pop(ctx); }, child: const Text('Cancel')),
          FilledButton(onPressed: () {
            final n = ctrl.text.trim();
            if (n.isNotEmpty) {
              context.read<AppState>().addTemplate(n, _controller?.text ?? '');
              ctrl.dispose();
              Navigator.pop(ctx);
            }
          }, child: const Text('Save')),
        ],
      ),
    );
  }

  String? _extractTable(SqlTab tab) {
    final sql = tab.sql.toUpperCase();
    final idx = sql.indexOf('FROM ');
    if (idx < 0) return null;
    final after = sql.substring(idx + 5).trimLeft();
    final parts = after.split(RegExp(r'[\s,;()]+'));
    return parts.isNotEmpty ? parts[0].replaceAll(RegExp('[\u0060\'\\"]'), '') : null;
  }

  void _genInsert(AppState s, SqlTab tab) {
    final cols = s.getResultColumns(tab.id);
    final rows = s.getResults(tab.id);
    if (cols == null || rows == null || tab.selectedRow == null) return;
    final row = rows[tab.selectedRow!];
    final table = _extractTable(tab);
    final vals = cols.map((c) {
      final v = row[c]; if (v == null) return 'NULL'; if (v is num) return v.toString();
      return "'${v.toString().replaceAll("'", "''")}'";
    }).join(', ');
    s.setEditorSql(tab, table != null ? 'INSERT INTO $table (${cols.join(', ')})\nVALUES ($vals);' : '-- INSERT INTO <table>\nVALUES ($vals);');
  }

  void _genUpdate(AppState s, SqlTab tab) {
    final cols = s.getResultColumns(tab.id);
    final rows = s.getResults(tab.id);
    if (cols == null || rows == null || tab.selectedRow == null) return;
    final row = rows[tab.selectedRow!];
    final table = _extractTable(tab);
    final sets = cols.map((c) { final v = row[c]; if (v == null) return '$c = NULL'; if (v is num) return '$c = $v'; return "$c = '${v.toString().replaceAll("'", "''")}'"; }).join(',\n  ');
    final where = cols.map((c) { final v = row[c]; if (v == null) return '$c IS NULL'; if (v is num) return '$c = $v'; return "$c = '${v.toString().replaceAll("'", "''")}'"; }).join(' AND\n  ');
    s.setEditorSql(tab, table != null ? 'UPDATE $table\nSET $sets\nWHERE $where\nLIMIT 1;' : '-- UPDATE <table>\nSET $sets\nWHERE $where\nLIMIT 1;');
  }

  void _genDelete(AppState s, SqlTab tab) {
    final cols = s.getResultColumns(tab.id);
    final rows = s.getResults(tab.id);
    if (cols == null || rows == null || tab.selectedRow == null) return;
    final row = rows[tab.selectedRow!];
    final table = _extractTable(tab);
    final where = cols.map((c) { final v = row[c]; if (v == null) return '$c IS NULL'; if (v is num) return '$c = $v'; return "$c = '${v.toString().replaceAll("'", "''")}'"; }).join(' AND\n  ');
    s.setEditorSql(tab, table != null ? 'DELETE FROM $table\nWHERE $where\nLIMIT 1;' : '-- DELETE FROM <table>\nWHERE $where\nLIMIT 1;');
  }
}
