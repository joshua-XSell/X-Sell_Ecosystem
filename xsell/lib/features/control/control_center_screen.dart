import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/employee.dart';
import '../../data/models/employee_application.dart';
import '../../data/repositories/employee_applications_repository.dart';
import '../../data/repositories/employee_repository.dart';
import '../../data/repositories/storage_repository.dart';
import '../../state/auth_provider.dart';
import 'employee_form_screen.dart';
import 'permissions_screen.dart';

class ControlCenterScreen extends StatefulWidget {
  const ControlCenterScreen({super.key});

  @override
  State<ControlCenterScreen> createState() => _ControlCenterScreenState();
}

class _ControlCenterScreenState extends State<ControlCenterScreen> {
  final _repo = EmployeeRepository();
  final _appsRepo = EmployeeApplicationsRepository();
  final _storage = StorageRepository(bucket: 'profile-pics');
  final _nationalIdStorage = StorageRepository(bucket: 'national_id');
  late Future<List<Employee>> _future;
  late Future<List<EmployeeApplication>> _appsFuture;

  @override
  void initState() {
    super.initState();
    _future = _repo.listAll();
    _appsFuture = _appsRepo.listPending();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _repo.listAll();
      _appsFuture = _appsRepo.listPending();
    });
  }

  Future<void> _approve(EmployeeApplication app) async {
    final auth = context.read<AuthProvider>();
    final reviewerId = auth.employee?.id;
    if (reviewerId == null) return;
    final ok = await _appsRepo.approve(app, reviewedById: reviewerId);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? 'Approved' : 'Failed to approve')),
      );
      _refresh();
    }
  }

  Future<void> _reject(EmployeeApplication app) async {
    final auth = context.read<AuthProvider>();
    final reviewerId = auth.employee?.id;
    if (reviewerId == null) return;
    final ok = await _appsRepo.reject(app, reviewedById: reviewerId);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? 'Rejected' : 'Failed to reject')),
      );
      _refresh();
    }
  }

  void _openForm({Employee? employee}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => EmployeeFormScreen(employee: employee)),
    );
    _refresh();
  }

  void _openPermissions(Employee employee) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PermissionsScreen(employee: employee)),
    );
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Control Center',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Add employees and manage roles',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: Colors.blueGrey),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Add Employee'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: DefaultTabController(
                length: isAdmin ? 2 : 1,
                child: Column(
                  children: [
                    TabBar(
                      isScrollable: true,
                      tabs: [
                        const Tab(text: 'Employees'),
                        if (isAdmin) const Tab(text: 'Applications'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: TabBarView(
                        children: [
                          RefreshIndicator(
                            onRefresh: _refresh,
                            child: FutureBuilder<List<Employee>>(
                              future: _future,
                              builder: (context, snapshot) {
                                if (snapshot.connectionState !=
                                    ConnectionState.done) {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                }
                                final data = snapshot.data ?? [];
                                if (data.isEmpty) {
                                  return const Center(
                                    child: Text('No employees yet'),
                                  );
                                }
                                return ListView.separated(
                                  itemCount: data.length,
                                  separatorBuilder: (context, index) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final e = data[index];
                                    return Card(
                                      child: ListTile(
                                        leading: CircleAvatar(
                                          backgroundImage:
                                              (e.profilePic ?? '').isNotEmpty
                                              ? NetworkImage(
                                                  _storage.publicUrl(
                                                    e.profilePic!,
                                                  ),
                                                )
                                              : null,
                                          child: (e.profilePic ?? '').isNotEmpty
                                              ? null
                                              : Text(
                                                  ((e.name ?? '—').isNotEmpty
                                                      ? (e.name!)
                                                            .substring(0, 1)
                                                            .toUpperCase()
                                                      : '—'),
                                                ),
                                        ),
                                        title: Text(e.name ?? '—'),
                                        subtitle: Text(e.title ?? '—'),
                                        trailing: Wrap(
                                          spacing: 8,
                                          children: [
                                            TextButton(
                                              onPressed: () =>
                                                  _openForm(employee: e),
                                              child: const Text('Edit'),
                                            ),
                                            if ((e.role ?? 'employee')
                                                    .toLowerCase() !=
                                                'admin')
                                              TextButton(
                                                onPressed: () =>
                                                    _openPermissions(e),
                                                child: const Text(
                                                  'Permissions',
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                          if (isAdmin)
                            RefreshIndicator(
                              onRefresh: _refresh,
                              child: FutureBuilder<List<EmployeeApplication>>(
                                future: _appsFuture,
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState !=
                                      ConnectionState.done) {
                                    return const Center(
                                      child: CircularProgressIndicator(),
                                    );
                                  }
                                  final apps = snapshot.data ?? [];
                                  if (apps.isEmpty) {
                                    return const Center(
                                      child: Text('No pending applications'),
                                    );
                                  }
                                  return ListView.separated(
                                    itemCount: apps.length,
                                    separatorBuilder: (context, index) =>
                                        const SizedBox(height: 8),
                                    itemBuilder: (itemContext, index) {
                                      final app = apps[index];
                                      return Card(
                                        child: ListTile(
                                          title: Text(
                                            '${app.firstName} ${app.lastName}',
                                          ),
                                          subtitle: Text(app.email ?? '—'),
                                          trailing: Wrap(
                                            spacing: 8,
                                            children: [
                                              if ((app.nationalIdPath ?? '')
                                                  .isNotEmpty)
                                                TextButton(
                                                  onPressed: () async {
                                                    final url =
                                                        await _nationalIdStorage
                                                            .signedUrl(
                                                              app.nationalIdPath!,
                                                            );
                                                    if (!mounted) {
                                                      return;
                                                    }
                                                    showDialog(
                                                      context: this.context,
                                                      builder:
                                                          (
                                                            dialogContext,
                                                          ) => AlertDialog(
                                                            title: const Text(
                                                              'national_id',
                                                            ),
                                                            content:
                                                                SelectableText(
                                                                  url,
                                                                ),
                                                            actions: [
                                                              TextButton(
                                                                onPressed: () =>
                                                                    Navigator.pop(
                                                                      dialogContext,
                                                                    ),
                                                                child:
                                                                    const Text(
                                                                      'Close',
                                                                    ),
                                                              ),
                                                            ],
                                                          ),
                                                    );
                                                  },
                                                  child: const Text(
                                                    'national_id',
                                                  ),
                                                ),
                                              TextButton(
                                                onPressed: () => _reject(app),
                                                style: TextButton.styleFrom(
                                                  foregroundColor: Colors.red,
                                                ),
                                                child: const Text('Reject'),
                                              ),
                                              FilledButton(
                                                onPressed: () => _approve(app),
                                                child: const Text('Approve'),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
