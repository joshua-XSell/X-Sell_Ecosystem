import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/employee.dart';
import '../../data/models/employee_permissions.dart';
import '../../data/repositories/employee_permissions_repository.dart';
import '../../state/auth_provider.dart';

class PermissionsScreen extends StatefulWidget {
  final Employee employee;
  const PermissionsScreen({super.key, required this.employee});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  final _repo = EmployeePermissionsRepository();

  late Future<void> _future;
  List<String> _keys = [];
  Map<String, bool> _flags = {};
  EmployeePermissions? _existing;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<void> _load() async {
    final keys = await _repo.getFlagKeys();
    final current = await _repo.getForEmployee(widget.employee.id!);
    setState(() {
      _keys = keys.isNotEmpty ? keys : const ['can_manage_sitaty'];
      _existing = current;
      _flags = {
        ...{for (final k in _keys) k: false},
        ...?current?.flags,
      };
    });
  }

  Future<void> _save() async {
    final grantedBy = context.read<AuthProvider>().employee?.id;
    final perms = EmployeePermissions(
      id: _existing?.id,
      employeeId: widget.employee.id!,
      flags: _flags,
      grantedBy: grantedBy,
      grantedAt: DateTime.now(),
    );
    try {
      await _repo.upsert(perms);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      print('Permission save error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Failed to save permissions. Check admin rights and database policies.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Permissions · ${widget.employee.name ?? ''}'),
      ),
      body: FutureBuilder<void>(
        future: _future,
        builder: (context, snapshot) {
          final isAdmin = context.watch<AuthProvider>().isAdmin;
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (_keys.isEmpty) {
            return const Center(
              child: Text(
                'No permission flags found. Add boolean columns to employee_permissions table.',
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: [
                    if (!isAdmin)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.0),
                        child: Text(
                          'View only. Admins can change permissions.',
                        ),
                      ),
                    Expanded(
                      child: ListView.separated(
                        itemCount: _keys.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final key = _keys[index];
                          final value = _flags[key] ?? false;
                          return SwitchListTile(
                            title: Text(key),
                            value: value,
                            onChanged: isAdmin
                                ? (v) => setState(() => _flags[key] = v)
                                : null,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: isAdmin ? _save : null,
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('Save'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
