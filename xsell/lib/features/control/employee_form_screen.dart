import 'package:flutter/material.dart';

import '../../data/models/employee.dart';
import '../../data/repositories/employee_repository.dart';

class EmployeeFormScreen extends StatefulWidget {
  final Employee? employee;
  const EmployeeFormScreen({super.key, this.employee});

  @override
  State<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends State<EmployeeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repo = EmployeeRepository();

  final _name = TextEditingController();
  final _title = TextEditingController();
  final _manager = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  String _role = 'employee';

  @override
  void initState() {
    super.initState();
    final e = widget.employee;
    if (e != null) {
      _name.text = e.name ?? '';
      _title.text = e.title ?? '';
      _manager.text = e.manager ?? '';
      _mobile.text = e.mobile ?? '';
      _email.text = e.email ?? '';
      _role = e.role ?? 'employee';
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _title.dispose();
    _manager.dispose();
    _mobile.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final e = Employee(
      id: widget.employee?.id,
      name: _name.text.trim(),
      title: _title.text.trim(),
      manager: _manager.text.trim(),
      mobile: _mobile.text.trim(),
      email: _email.text.trim(),
      role: _role,
    );
    await _repo.upsert(e);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.employee == null ? 'Add Employee' : 'Edit Employee'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _field(_name, 'Name'),
              _field(_title, 'Title'),
              _field(_manager, 'Manager'),
              _field(_mobile, 'Mobile', keyboard: TextInputType.phone),
              _field(_email, 'Email', keyboard: TextInputType.emailAddress),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('Role'),
                  const SizedBox(width: 12),
                  DropdownButton<String>(
                    value: _role,
                    items: const [
                      DropdownMenuItem(
                        value: 'employee',
                        child: Text('Employee'),
                      ),
                      DropdownMenuItem(value: 'admin', child: Text('Admin')),
                    ],
                    onChanged: (v) => setState(() => _role = v ?? 'employee'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    TextInputType? keyboard,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: keyboard,
        decoration: InputDecoration(labelText: label),
        validator: (v) => v == null || v.isEmpty ? 'Required' : null,
      ),
    );
  }
}
