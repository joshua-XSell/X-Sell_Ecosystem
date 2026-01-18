import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../data/models/employee.dart';
import '../../data/repositories/employee_repository.dart';
import '../../data/repositories/storage_repository.dart';
import '../../state/auth_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _storage = StorageRepository(bucket: 'profile-pics');
  final _employees = EmployeeRepository();
  bool _busy = false;

  Future<void> _changePhoto() async {
    final auth = context.read<AuthProvider>();
    final e = auth.employee;
    if (e?.id == null) return;
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (file == null) return;
    setState(() => _busy = true);
    final bytes = await file.readAsBytes();
    final userId = e!.userId ?? e.id.toString();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final path = 'employees/${userId}_$ts.jpg';
    final oldPath = e.profilePic;
    try {
      await _storage.uploadBytes(
        path: path,
        bytes: bytes,
        contentType: 'image/jpeg',
      );
      await _employees.upsert(Employee(id: e.id, profilePic: path));
      if ((oldPath ?? '').isNotEmpty && oldPath != path) {
        await _storage.remove(oldPath!);
      }
      await context.read<AuthProvider>().refreshEmployee();
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _removePhoto() async {
    final auth = context.read<AuthProvider>();
    final e = auth.employee;
    if (e?.id == null) return;
    if ((e!.profilePic ?? '').isEmpty) return;
    setState(() => _busy = true);
    try {
      final path = e.profilePic!;
      await _storage.remove(path);
      await _employees.upsert(Employee(id: e.id, profilePic: null));
      await context.read<AuthProvider>().refreshEmployee();
    } finally {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final employee = context.watch<AuthProvider>().employee;
    final displayName = employee?.name ?? '';
    final avatarInitial = displayName.isNotEmpty
        ? displayName.substring(0, 1).toUpperCase()
        : '—';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundImage: (employee?.profilePic ?? '').isNotEmpty
                        ? CachedNetworkImageProvider(
                            _storage.publicUrl(employee!.profilePic!),
                          )
                        : null,
                    child: (employee?.profilePic ?? '').isNotEmpty
                        ? null
                        : Text(
                            avatarInitial,
                            style: const TextStyle(fontSize: 28),
                          ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    displayName.isNotEmpty ? displayName : '—',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (employee?.title != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      employee!.title!,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: Colors.blueGrey),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Divider(),
                  _row('Manager', employee?.manager),
                  _row('Mobile', employee?.mobile),
                  _row('Email', employee?.email),
                  _row('Role', employee?.role),
                  _row(
                    'Start Date',
                    employee?.startDate?.toString().split(' ').first,
                  ),
                  _row(
                    'Birth Date',
                    employee?.birthDate?.toString().split(' ').first,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _busy ? null : _changePhoto,
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: Text(_busy ? 'Uploading...' : 'Change Photo'),
                  ),
                  const SizedBox(height: 8),
                  if ((employee?.profilePic ?? '').isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _removePhoto,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remove Photo'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String title, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: const TextStyle(color: Colors.blueGrey)),
          ),
          Text(value == null || value.isEmpty ? '—' : value),
        ],
      ),
    );
  }
}
