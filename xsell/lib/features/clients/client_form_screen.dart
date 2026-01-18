import 'package:flutter/material.dart';

import '../../data/models/employee.dart';
import '../../data/repositories/client_repository.dart';
import '../../data/repositories/employee_repository.dart';
import '../common/widgets/form_controls.dart';

class ClientFormScreen extends StatefulWidget {
  final int? clientId;
  const ClientFormScreen({super.key, this.clientId});

  @override
  State<ClientFormScreen> createState() => _ClientFormScreenState();
}

class _ClientFormScreenState extends State<ClientFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repo = ClientRepository();
  final _employeeRepo = EmployeeRepository();

  final _customerName = TextEditingController();
  final _opportunityName = TextEditingController();
  String? _stage;
  final _projectType = TextEditingController();
  final _contactPerson = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _website = TextEditingController();
  DateTime? _closingDate;

  int? _ownerId;
  String? _ownerLabel;

  List<Employee> _employees = const [];

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _prime();
  }

  Future<void> _prime() async {
    setState(() => _loading = true);
    // Load employees for owner selector
    _employees = await _employeeRepo.listAll();

    if (widget.clientId != null) {
      final c = await _repo.getById(widget.clientId!);
      if (c != null) {
        _customerName.text = c.customerName ?? '';
        _opportunityName.text = c.opportunityName ?? '';
        _stage = c.stage;
        _projectType.text = c.projectType ?? '';
        _contactPerson.text = c.contactPerson ?? '';
        _email.text = c.email ?? '';
        _mobile.text = c.mobile ?? '';
        _website.text = c.customerWebsite ?? '';
        _closingDate = c.dealClosingDate;
        _ownerId = c.opportunityOwnerId;
        final found = _employees.where((e) => e.id == _ownerId).toList();
        if (found.isNotEmpty) {
          _ownerLabel = found.first.name;
        }
      }
    }
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _customerName.dispose();
    _opportunityName.dispose();
    _projectType.dispose();
    _contactPerson.dispose();
    _email.dispose();
    _mobile.dispose();
    _website.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final body = {
      if (widget.clientId != null) 'id': widget.clientId,
      'customer_name': _customerName.text.trim(),
      'opportunity_name': _opportunityName.text.trim(),
      'stage': _stage,
      'project_type': _projectType.text.trim(),
      'contact_person': _contactPerson.text.trim(),
      'email': _email.text.trim(),
      'mobile': _mobile.text.trim(),
      'customer_website': _website.text.trim(),
      'deal_closing_date': _closingDate?.toIso8601String(),
      'opportunity_owner_id': _ownerId,
    }..removeWhere((k, v) => v == null || (v is String && v.isEmpty));
    await _repo.upsert(body);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final stageOptions = [
      'Select...',
      'Prospect',
      'Qualify',
      'Technical Proposal',
      'Financial Proposal',
      'Negotiation',
      'Closed Won',
      'Closed Cancelled',
      'Closed Lost',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.clientId == null ? 'Add New Opportunity' : 'Edit Opportunity',
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppTextField(
                              controller: _customerName,
                              label: 'Customer Company/Individual Name',
                              requiredMark: true,
                              keyboard: TextInputType.name,
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _opportunityName,
                              label: 'Opportunity Name',
                              requiredMark: true,
                            ),
                            const SizedBox(height: 12),
                            SelectField(
                              label: 'Stage',
                              requiredMark: true,
                              value: _stage,
                              options: stageOptions,
                              onChanged: (v) => setState(
                                () => _stage = v == 'Select...' ? null : v,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SearchSelectField(
                              label: 'Opportunity Owner',
                              requiredMark: true,
                              valueLabel: _ownerLabel,
                              loader: (q) async {
                                final ql = q.toLowerCase();
                                return _employees
                                    .where(
                                      (e) => (e.name ?? '')
                                          .toLowerCase()
                                          .contains(ql),
                                    )
                                    .map((e) => e.name ?? '')
                                    .where((e) => e.isNotEmpty)
                                    .toList();
                              },
                              onChanged: (label) {
                                final found = _employees.firstWhere(
                                  (e) => (e.name ?? '') == label,
                                  orElse: () => const Employee(),
                                );
                                setState(() {
                                  _ownerId = found.id;
                                  _ownerLabel = found.name;
                                });
                              },
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _projectType,
                              label: 'Project Type',
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _contactPerson,
                              label: 'Contact Person Name',
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _email,
                              label: 'Email',
                              keyboard: TextInputType.emailAddress,
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _mobile,
                              label: 'Mobile Number',
                              keyboard: TextInputType.phone,
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _website,
                              label: 'Customer Website',
                              keyboard: TextInputType.url,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              readOnly: true,
                              onTap: () async {
                                final now = DateTime.now();
                                final d = await showDatePicker(
                                  context: context,
                                  firstDate: DateTime(now.year - 1),
                                  lastDate: DateTime(now.year + 5),
                                  initialDate: _closingDate ?? now,
                                );
                                if (d != null) setState(() => _closingDate = d);
                              },
                              decoration: const InputDecoration(
                                labelText: 'Deal Expected Closing Date',
                                suffixIcon: Icon(Icons.event),
                              ),
                              controller: TextEditingController(
                                text: _closingDate == null
                                    ? ''
                                    : _closingDate!
                                          .toIso8601String()
                                          .split('T')
                                          .first,
                              ),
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
                  ),
                ),
              ),
            ),
    );
  }
}
