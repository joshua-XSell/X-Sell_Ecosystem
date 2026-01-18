import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/repositories/employee_applications_repository.dart';
import '../../data/repositories/storage_repository.dart';

class ApplyFormScreen extends StatefulWidget {
  const ApplyFormScreen({super.key});

  @override
  State<ApplyFormScreen> createState() => _ApplyFormScreenState();
}

class _ApplyFormScreenState extends State<ApplyFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _age = TextEditingController();
  bool? _hasSalesExperience;
  final _years = TextEditingController();
  final _contacts = TextEditingController();
  bool? _currentlyEmployed;
  final _where = TextEditingController();
  final _title = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  Uint8List? _nationalIdBytes;
  String? _nationalIdFilename;

  bool _loading = false;
  String? _error;

  final _repo = EmployeeApplicationsRepository();
  final _storage = StorageRepository(bucket: 'national_id');

  SupabaseClient get _client => Supabase.instance.client;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _age.dispose();
    _years.dispose();
    _contacts.dispose();
    _where.dispose();
    _title.dispose();
    _mobile.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _pickNationalId() async {
    final f = await _picker.pickImage(source: ImageSource.gallery);
    if (f == null) return;
    final bytes = await f.readAsBytes();
    setState(() {
      _nationalIdBytes = bytes;
      _nationalIdFilename = f.name;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_password.text != _confirm.text) {
      setState(() => _error = 'Passwords do not match');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _client.auth.signUp(
        email: _email.text.trim(),
        password: _password.text.trim(),
        data: {
          'full_name': '${_firstName.text.trim()} ${_lastName.text.trim()}'
              .trim(),
        },
      );

      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('Signup succeeded but session not available');
      }

      String? nationalIdPath;
      if (_nationalIdBytes != null) {
        final path =
            '$userId/${DateTime.now().millisecondsSinceEpoch}_${_nationalIdFilename ?? 'national_id.jpg'}';
        await _storage.uploadBytes(
          path: path,
          bytes: _nationalIdBytes!,
          contentType: 'image/jpeg',
        );
        nationalIdPath = path;
      }

      await _repo.submit(
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        age: int.tryParse(_age.text.trim()),
        hasSalesExperience: _hasSalesExperience,
        salesExperienceYears: int.tryParse(_years.text.trim()),
        phoneContactsCount: int.tryParse(_contacts.text.trim()),
        currentlyEmployed: _currentlyEmployed,
        currentEmployer: _where.text.trim(),
        currentTitle: _title.text.trim(),
        mobile: _mobile.text.trim(),
        email: _email.text.trim(),
        nationalIdPath: nationalIdPath,
      );

      if (!mounted) return;
      context.go('/application-status');
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Apply to Join X-Sell')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    "Let's get to know you a little better:",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  _field(_firstName, 'First name', requiredField: true),
                  _field(_lastName, 'Last name', requiredField: true),
                  _field(
                    _age,
                    'How old are you?',
                    keyboard: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  _boolChoice(
                    label: 'Do you have any sales experience?',
                    value: _hasSalesExperience,
                    onChanged: (v) => setState(() => _hasSalesExperience = v),
                  ),
                  _field(
                    _years,
                    'How many years?',
                    keyboard: TextInputType.number,
                  ),
                  _field(
                    _contacts,
                    'How many contacts do you have on your phone?',
                    keyboard: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  _boolChoice(
                    label: 'Are you currently employed?',
                    value: _currentlyEmployed,
                    onChanged: (v) => setState(() => _currentlyEmployed = v),
                  ),
                  _field(_where, 'Where?'),
                  _field(_title, 'Title?'),
                  _field(
                    _mobile,
                    'Mobile number',
                    keyboard: TextInputType.phone,
                  ),
                  _field(
                    _email,
                    'Email',
                    keyboard: TextInputType.emailAddress,
                    requiredField: true,
                  ),
                  _field(
                    _password,
                    'Password',
                    obscure: true,
                    requiredField: true,
                  ),
                  _field(
                    _confirm,
                    'Confirm password',
                    obscure: true,
                    requiredField: true,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _loading ? null : _pickNationalId,
                    icon: const Icon(Icons.upload_file),
                    label: Text(
                      _nationalIdFilename == null
                          ? 'Upload national ID'
                          : 'Uploaded: $_nationalIdFilename',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Submit Application'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    TextInputType? keyboard,
    bool obscure = false,
    bool requiredField = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: keyboard,
        obscureText: obscure,
        decoration: InputDecoration(labelText: label),
        validator: (v) {
          if (!requiredField) return null;
          if (v == null || v.trim().isEmpty) return 'Required';
          return null;
        },
      ),
    );
  }

  Widget _boolChoice({
    required String label,
    required bool? value,
    required ValueChanged<bool?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            children: [
              ChoiceChip(
                label: const Text('Yes'),
                selected: value == true,
                onSelected: (_) => onChanged(true),
              ),
              ChoiceChip(
                label: const Text('No'),
                selected: value == false,
                onSelected: (_) => onChanged(false),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
