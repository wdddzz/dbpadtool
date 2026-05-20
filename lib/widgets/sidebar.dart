import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/entities.dart';
import '../services/app_state.dart';
import 'connection_dialog.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final templates = appState.templates;
    final activeTabId = appState.activeTab?.id;
    final templateCount = templates.isNotEmpty ? templates.length + 1 : 0;
    final itemCount = appState.connections.length + templateCount;

    return Container(
      width: 200,
      color: Colors.grey.shade100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPanelHeader(context),
          Container(height: 1, color: Colors.grey.shade300),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: itemCount,
              itemBuilder: (ctx, index) {
                if (index < appState.connections.length) {
                  return _connRow(ctx, appState, appState.connections[index], activeTabId);
                }
                if (index == appState.connections.length) {
                  return _templatesHeader(templates);
                }
                return _templateRow(ctx, templates[index - appState.connections.length - 1]);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanelHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
      child: Row(
        children: [
          const Icon(Icons.storage, size: 16, color: Colors.blue),
          const SizedBox(width: 6),
          const Text('Connections', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const Spacer(),
          GestureDetector(
            onTap: () => showDialog(context: context, builder: (_) => const ConnectionDialog()),
            child: Container(width: 28, height: 28, alignment: Alignment.center, child: const Icon(Icons.add_circle_outline, size: 18, color: Colors.blue)),
          ),
        ],
      ),
    );
  }

  Widget _connRow(BuildContext context, AppState s, ConnectionEntity c, String? activeTabId) {
    final exp = s.connExpanded[c.id] ?? false;
    final tabs = s.tabsByConn[c.id] ?? [];
    final schemas = s.schemaCache[c.id] ?? [];
    final qExp = s.folderExpanded['query_${c.id}'] ?? true;
    final tExp = s.folderExpanded['table_${c.id}'] ?? false;
    final vExp = s.folderExpanded['view_${c.id}'] ?? false;
    final fExp = s.folderExpanded['function_${c.id}'] ?? false;
    final loading = s.isLoading && s.activeConnection?.id == c.id;
    final rb = context.read<AppState>();

    final tables = schemas.where((n) => n.type == SchemaType.table).toList();
    final views = schemas.where((n) => n.type == SchemaType.view).toList();
    final funcs = schemas.where((n) => n.type == SchemaType.function).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => rb.toggleConnection(c.id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            child: Row(
              children: [
                Icon(exp ? Icons.expand_more : Icons.chevron_right, size: 14, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                const Icon(Icons.cloud, size: 14, color: Colors.blue),
                const SizedBox(width: 4),
                Expanded(child: Text(c.name, style: const TextStyle(fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis)),
                if (loading) const SizedBox(width: 10, height: 10, child: _LoadingDot()),
                GestureDetector(
                  onTap: () => _connMenu(context, c, rb),
                  child: Padding(padding: const EdgeInsets.all(2), child: Icon(Icons.more_vert, size: 14, color: Colors.grey.shade600)),
                ),
              ],
            ),
          ),
        ),
        if (exp) ...[
          _folder('Query', tabs.length, qExp,
              () => rb.toggleFolder('query_${c.id}'),
              () => rb.addTab(c.id),
              [for (final t in tabs) _tabRow(context, c.id, t, activeTabId)]),
          if (tables.isNotEmpty)
            _folder('Tables', tables.length, tExp,
                () => rb.toggleFolder('table_${c.id}'),
                null,
                [for (final t in tables) _schemaRow(context, c, t, Colors.blue)]),
          if (views.isNotEmpty)
            _folder('Views', views.length, vExp,
                () => rb.toggleFolder('view_${c.id}'),
                null,
                [for (final v in views) _schemaRow(context, c, v, Colors.green)]),
          if (funcs.isNotEmpty)
            _folder('Functions', funcs.length, fExp,
                () => rb.toggleFolder('function_${c.id}'),
                null,
                [for (final f in funcs) _schemaRow(context, c, f, Colors.orange)]),
          if (schemas.isEmpty && !loading)
            GestureDetector(
              onTap: () => rb.loadSchema(c.id),
              child: Padding(
                padding: const EdgeInsets.only(left: 24, top: 3, bottom: 3),
                child: Row(
                  children: [
                    const Icon(Icons.download, size: 12, color: Colors.blue),
                    const SizedBox(width: 4),
                    Text('Load schema objects...', style: TextStyle(fontSize: 10, color: Colors.blue.shade700)),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _folder(String name, int count, bool expanded, VoidCallback toggle, VoidCallback? add, List<Widget> kids) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: toggle,
          child: Padding(
            padding: const EdgeInsets.only(left: 20, right: 4, top: 3, bottom: 3),
            child: Row(
              children: [
                const Icon(Icons.chevron_right, size: 12, color: Colors.grey),
                const SizedBox(width: 2),
                Expanded(child: Text('$name ($count)', style: const TextStyle(fontSize: 11, color: Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis)),
                if (add != null)
                  GestureDetector(
                    onTap: add,
                    child: Container(width: 22, height: 22, alignment: Alignment.center, child: const Icon(Icons.add, size: 14, color: Colors.blue)),
                  ),
              ],
            ),
          ),
        ),
        if (expanded) ...kids,
      ],
    );
  }

  Widget _tabRow(BuildContext context, int connId, SqlTab tab, String? activeTabId) {
    final sel = activeTabId == tab.id;
    final color = sel ? Colors.blue : Colors.black87;
    final bg = sel ? Colors.blue.shade50 : null;
    return GestureDetector(
      onTap: () => context.read<AppState>().selectTab(connId, tab),
      child: Container(
        color: bg,
        padding: const EdgeInsets.only(left: 34, right: 2, top: 3, bottom: 3),
        child: Row(
          children: [
            Expanded(child: Text(tab.title, style: TextStyle(fontSize: 11, color: color), maxLines: 1, overflow: TextOverflow.ellipsis)),
            GestureDetector(
              onTap: () => context.read<AppState>().closeTab(connId, tab),
              child: Container(width: 22, height: 22, alignment: Alignment.center, child: const Icon(Icons.close, size: 12, color: Colors.grey)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _schemaRow(BuildContext context, ConnectionEntity conn, SchemaNode node, Color color) {
    final icon = node.type == SchemaType.table ? Icons.table_chart : node.type == SchemaType.view ? Icons.visibility : Icons.functions;
    return GestureDetector(
      onTap: () {
        final sql = node.type == SchemaType.table ? 'SELECT * FROM ${node.name} LIMIT 100;'
            : node.type == SchemaType.view ? 'SELECT * FROM ${node.name} LIMIT 100;'
            : 'SELECT ${node.name}();';
        final s = context.read<AppState>();
        s.addTab(conn.id);
        s.activeTab!.title = node.name;
        s.setEditorSql(s.activeTab!, sql);
      },
      child: Padding(
        padding: const EdgeInsets.only(left: 40, right: 4, top: 3, bottom: 3),
        child: Row(
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Expanded(child: Text(node.name, style: const TextStyle(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }

  Widget _templatesHeader(List<SqlTemplate> templates) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(height: 1, color: Colors.grey.shade300),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 4, 2),
          child: Row(
            children: [
              const Icon(Icons.description_outlined, size: 12, color: Colors.blue),
              const SizedBox(width: 4),
              Text('Templates (${templates.length})', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blue)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _templateRow(BuildContext context, SqlTemplate tpl) {
    return GestureDetector(
      onTap: () => context.read<AppState>().loadTemplate(tpl),
      child: Padding(
        padding: const EdgeInsets.only(left: 24, right: 2, top: 4, bottom: 4),
        child: Row(
          children: [
            const Icon(Icons.bookmark_outline, size: 12, color: Colors.grey),
            const SizedBox(width: 4),
            Expanded(child: Text(tpl.name, style: const TextStyle(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis)),
            GestureDetector(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Delete Template'),
                    content: Text('Delete "${tpl.name}"?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                      FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red),
                          onPressed: () { context.read<AppState>().deleteTemplate(tpl.id); Navigator.pop(context); },
                          child: const Text('Delete')),
                    ],
                  ),
                );
              },
              child: const Padding(padding: EdgeInsets.all(2), child: Icon(Icons.more_horiz, size: 12, color: Colors.grey)),
            ),
          ],
        ),
      ),
    );
  }

  void _connMenu(BuildContext context, ConnectionEntity conn, AppState s) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        children: [
          SimpleDialogOption(
            onPressed: () { Navigator.pop(ctx); showDialog(context: context, builder: (_) => ConnectionDialog(initialConnection: conn)); },
            child: const Text('Edit'),
          ),
          SimpleDialogOption(
            onPressed: () { Navigator.pop(ctx); s.loadSchema(conn.id); },
            child: const Text('Refresh Schema'),
          ),
          SimpleDialogOption(
            onPressed: () {
              Navigator.pop(ctx);
              showDialog(context: context, builder: (_) => AlertDialog(
                title: const Text('Delete Connection'),
                content: Text('Delete "${conn.name}"?'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                  FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red),
                      onPressed: () { s.deleteConnection(conn.id); Navigator.pop(context); },
                      child: const Text('Delete')),
                ],
              ));
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _LoadingDot extends StatelessWidget {
  const _LoadingDot();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10, height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(width: 1.5, color: Colors.blue.shade300, strokeAlign: BorderSide.strokeAlignOutside),
        gradient: const SweepGradient(colors: [Color(0xFF42A5F5), Color(0x0042A5F5)]),
      ),
    );
  }
}
