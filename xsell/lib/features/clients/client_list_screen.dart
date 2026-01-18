import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/client.dart';
import '../../data/models/employee.dart';
import '../../data/repositories/client_repository.dart';
import '../../data/repositories/employee_repository.dart';
import '../../data/repositories/storage_repository.dart';
import '../../state/auth_provider.dart';
import 'client_form_screen.dart';

class ClientListScreen extends StatefulWidget {
  const ClientListScreen({super.key});

  @override
  State<ClientListScreen> createState() => _ClientListScreenState();
}

class _ClientListScreenState extends State<ClientListScreen> {
  final _repo = ClientRepository();
  final _empRepo = EmployeeRepository();
  final _storage = StorageRepository(bucket: 'profile-pics');
  late Future<List<ClientModel>> _future;
  late Future<List<Employee>> _empFuture;

  @override
  void initState() {
    super.initState();
    _future = _repo.listAll();
    _empFuture = _empRepo.listAll();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _repo.listAll();
      _empFuture = _empRepo.listAll();
    });
  }

  void _openForm({ClientModel? client}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ClientFormScreen(clientId: client?.id)),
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
                        'Client List',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage clients & leads for your team',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: Colors.blueGrey),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.add),
                  label: const Text('Add New'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: FutureBuilder<List<ClientModel>>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final clients = snapshot.data ?? [];
                    if (clients.isEmpty) {
                      return const Center(child: Text('No clients yet'));
                    }
                    return FutureBuilder<List<Employee>>(
                      future: _empFuture,
                      builder: (context, empSnap) {
                        if (empSnap.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        final employees = empSnap.data ?? const <Employee>[];
                        return ListView.separated(
                          itemCount: clients.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final c = clients[index];
                            final owner = employees.firstWhere(
                              (e) => e.id == c.opportunityOwnerId,
                              orElse: () => const Employee(),
                            );
                            final ownerPic = owner.profilePic;
                            final ownerInitial = (owner.name ?? '—').isNotEmpty
                                ? (owner.name!)
                                      .trim()
                                      .substring(0, 1)
                                      .toUpperCase()
                                : '—';
                            return Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundImage: (ownerPic ?? '').isNotEmpty
                                      ? NetworkImage(
                                          _storage.publicUrl(ownerPic!),
                                        )
                                      : null,
                                  child: (ownerPic ?? '').isNotEmpty
                                      ? null
                                      : Text(ownerInitial),
                                ),
                                title: Text(c.customerName ?? '—'),
                                subtitle: Text(
                                  '${c.opportunityName ?? '—'} • ${c.stage ?? '—'}',
                                ),
                                trailing: Wrap(
                                  spacing: 8,
                                  children: [
                                    TextButton(
                                      onPressed: () => _openForm(client: c),
                                      child: const Text('Edit'),
                                    ),
                                    if (isAdmin)
                                      TextButton(
                                        onPressed: () async {
                                          await _repo.delete(c.id);
                                          _refresh();
                                        },
                                        style: TextButton.styleFrom(
                                          foregroundColor: Colors.red,
                                        ),
                                        child: const Text('Delete'),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
