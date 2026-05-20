import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/entities.dart';
import '../services/app_state.dart';

class ResultTable extends StatefulWidget {
  final SqlTab tab;
  const ResultTable({super.key, required this.tab});

  @override
  State<ResultTable> createState() => _ResultTableState();
}

class _ResultTableState extends State<ResultTable> {
  int? _localSel;

  @override
  void initState() {
    super.initState();
    _localSel = widget.tab.selectedRow;
  }

  @override
  void didUpdateWidget(ResultTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tab.id != widget.tab.id || oldWidget.tab.selectedRow != widget.tab.selectedRow) {
      _localSel = widget.tab.selectedRow;
    }
  }

  void _toggleRow(int index) {
    final newVal = _localSel == index ? null : index;
    setState(() => _localSel = newVal);
    // Sync to AppState so toolbar buttons react
    context.read<AppState>().selectRow(widget.tab, newVal);
  }

  @override
  Widget build(BuildContext context) {
    final columns = context.select<AppState, List<String>?>((s) => s.getResultColumns(widget.tab.id));
    final rows = context.select<AppState, List<Map<String, dynamic>>?>((s) => s.getResults(widget.tab.id));

    if (columns == null || rows == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.table_chart_outlined, size: 32, color: Colors.grey.shade400),
            const SizedBox(height: 4),
            Text('Run a query to see results', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
          ],
        ),
      );
    }

    if (rows.isEmpty) {
      return const Center(
        child: Text('0 rows returned', style: TextStyle(fontSize: 12, color: Colors.grey)),
      );
    }

    final allColumns = ['', '#', ...columns];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          headingRowHeight: 32,
          dataRowMinHeight: 28,
          dataRowMaxHeight: 32,
          columnSpacing: 12,
          headingTextStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          dataTextStyle: const TextStyle(fontSize: 11),
          columns: allColumns.map((c) {
            if (c == '') return const DataColumn(label: SizedBox(width: 20));
            return DataColumn(label: Text(c), numeric: c == '#');
          }).toList(),
          rows: List.generate(rows.length, (i) {
            final row = rows[i];
            final isSelected = _localSel == i;
            return DataRow(
              color: isSelected
                  ? WidgetStatePropertyAll(Theme.of(context).colorScheme.primaryContainer.withAlpha(40))
                  : null,
              cells: [
                DataCell(GestureDetector(
                  onTap: () => _toggleRow(i),
                  child: Icon(
                    isSelected ? Icons.check_box : Icons.check_box_outline_blank,
                    size: 16,
                    color: isSelected ? Theme.of(context).colorScheme.primary : Colors.grey.shade400,
                  ),
                )),
                DataCell(Text('${i + 1}', style: const TextStyle(fontSize: 10, color: Colors.grey))),
                ...columns.map((col) {
                  final val = row[col];
                  final display = val == null ? 'NULL' : val.toString();
                  return DataCell(
                    GestureDetector(
                      onDoubleTap: () {
                        Clipboard.setData(ClipboardData(text: display));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Copied: $display'), duration: const Duration(seconds: 1)),
                        );
                      },
                      child: Text(display, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  );
                }),
              ],
            );
          }),
        ),
      ),
    );
  }
}
