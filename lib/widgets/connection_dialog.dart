import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/entities.dart';
import '../services/app_state.dart';
import '../services/database_service.dart';

class ConnectionDialog extends StatefulWidget {
  final ConnectionEntity? initialConnection;
  const ConnectionDialog({super.key, this.initialConnection});

  @override
  State<ConnectionDialog> createState() => _ConnectionDialogState();
}

class _ConnectionDialogState extends State<ConnectionDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _hostController;
  late TextEditingController _portController;
  late TextEditingController _dbController;
  late TextEditingController _userController;
  late TextEditingController _passController;
  late TextEditingController _charsetController;

  String _selectedType = 'MYSQL';
  String _selectedTimezone = 'UTC';
  bool _useSSL = false;
  bool _isTesting = false;
  String? _testResult;
  bool _testSuccess = false;

  final Map<String, int> _defaultPorts = {
    'MYSQL': 3306,
    'POSTGRESQL': 5432,
    'TIDB': 4000,
    'SQLSERVER': 1433,
  };

  final List<String> _timezones = [
    'UTC',
    'Asia/Shanghai',
    'Asia/Tokyo',
    'Asia/Seoul',
    'Asia/Hong_Kong',
    'Asia/Singapore',
    'America/New_York',
    'America/Chicago',
    'America/Los_Angeles',
    'Europe/London',
    'Europe/Paris',
    'Europe/Berlin',
    'Australia/Sydney',
  ];

  bool get _isEditing => widget.initialConnection != null;

  @override
  void initState() {
    super.initState();
    final conn = widget.initialConnection;
    _nameController = TextEditingController(text: conn?.name ?? '');
    _hostController = TextEditingController(text: conn?.host ?? '');
    _portController = TextEditingController(text: (conn?.port ?? 3306).toString());
    _dbController = TextEditingController(text: conn?.database ?? '');
    _userController = TextEditingController(text: conn?.username ?? '');
    _passController = TextEditingController(text: conn?.password ?? '');
    _charsetController = TextEditingController(text: conn?.charset ?? 'UTF-8');
    _selectedType = conn?.type ?? 'MYSQL';
    _selectedTimezone = conn?.timezone.isNotEmpty == true ? conn!.timezone : 'UTC';
    _useSSL = conn?.useSSL ?? false;
  }

  void _updatePort() {
    if (!_isEditing) {
      _portController.text = _defaultPorts[_selectedType].toString();
    }
  }

  Future<void> _testConnection() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isTesting = true; _testResult = null; });

    final conn = _buildConnection();
    final result = await DatabaseService.connectAndTest(conn);
    if (mounted) {
      setState(() {
        _isTesting = false;
        _testResult = result['message'];
        _testSuccess = result['success'] == true;
      });
    }
  }

  ConnectionEntity _buildConnection() {
    return ConnectionEntity(
      id: widget.initialConnection?.id ?? 0,
      name: _nameController.text,
      type: _selectedType,
      host: _hostController.text,
      port: int.tryParse(_portController.text) ?? _defaultPorts[_selectedType]!,
      database: _dbController.text,
      username: _userController.text,
      password: _passController.text,
      useSSL: _useSSL,
      charset: _charsetController.text,
      timezone: _selectedTimezone,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _hostController.dispose();
    _portController.dispose();
    _dbController.dispose();
    _userController.dispose();
    _passController.dispose();
    _charsetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit Connection' : 'New Connection'),
      content: SizedBox(
        width: 450,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Name', hintText: 'My Database'),
                  validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedType,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(value: 'MYSQL', child: Text('MySQL')),
                    DropdownMenuItem(value: 'POSTGRESQL', child: Text('PostgreSQL')),
                    DropdownMenuItem(value: 'TIDB', child: Text('TiDB')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _selectedType = v);
                      _updatePort();
                    }
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _hostController,
                        decoration: const InputDecoration(labelText: 'Host', hintText: 'localhost'),
                        validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 90,
                      child: TextFormField(
                        controller: _portController,
                        decoration: const InputDecoration(labelText: 'Port'),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _dbController,
                  decoration: const InputDecoration(labelText: 'Database', hintText: 'mydb'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _userController,
                        decoration: const InputDecoration(labelText: 'Username'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _passController,
                        decoration: const InputDecoration(labelText: 'Password'),
                        obscureText: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _charsetController,
                        decoration: const InputDecoration(labelText: 'Charset', hintText: 'UTF-8'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedTimezone,
                        decoration: const InputDecoration(labelText: 'Timezone', contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                        isExpanded: true,
                        items: _timezones.map((tz) => DropdownMenuItem(value: tz, child: Text(tz, style: const TextStyle(fontSize: 13)))).toList(),
                        onChanged: (v) => setState(() => _selectedTimezone = v ?? 'UTC'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                CheckboxListTile(
                  title: const Text('Use SSL'),
                  value: _useSSL,
                  onChanged: (v) => setState(() => _useSSL = v ?? false),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                ),
                if (_testResult != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    margin: const EdgeInsets.only(top: 8),
                    decoration: BoxDecoration(
                      color: _testSuccess ? Colors.green.withValues(alpha: 0.08) : Colors.red.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _testSuccess ? Colors.green.withValues(alpha: 0.3) : Colors.red.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(_testSuccess ? Icons.check_circle : Icons.error, color: _testSuccess ? Colors.green : Colors.red, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _testResult!,
                            style: TextStyle(fontSize: 12, color: _testSuccess ? Colors.green.shade800 : Colors.red.shade800),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        OutlinedButton(
          onPressed: _isTesting ? null : _testConnection,
          child: _isTesting
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Test'),
        ),
        FilledButton(
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final conn = _buildConnection();
            final appState = context.read<AppState>();
            if (_isEditing) {
              await appState.updateConnection(conn);
            } else {
              await appState.addConnection(conn);
            }
            if (mounted) Navigator.pop(context);
          },
          child: Text(_isEditing ? 'Update' : 'Save'),
        ),
      ],
    );
  }
}
