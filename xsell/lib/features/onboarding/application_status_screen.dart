import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/employee_applications_repository.dart';
import '../../state/auth_provider.dart';

class ApplicationStatusScreen extends StatefulWidget {
  const ApplicationStatusScreen({super.key});

  @override
  State<ApplicationStatusScreen> createState() =>
      _ApplicationStatusScreenState();
}

class _ApplicationStatusScreenState extends State<ApplicationStatusScreen> {
  final _repo = EmployeeApplicationsRepository();
  bool _loading = true;
  String? _status;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);

    final auth = context.read<AuthProvider>();
    final mine = await _repo.getMine();

    await auth.refreshEmployee();
    if (!mounted) return;

    setState(() {
      _status = mine?.status;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Application Status'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => context.read<AuthProvider>().logout(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.hourglass_bottom,
                        size: 64,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _status == null
                            ? 'No application found'
                            : _status == 'approved'
                            ? 'Approved'
                            : _status == 'rejected'
                            ? 'Rejected'
                            : 'Under review',
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _status == 'approved'
                            ? 'Your application was approved. Please sign out and sign in again if you still see this screen.'
                            : _status == 'rejected'
                            ? 'Your application was rejected.'
                            : 'Your application is under review, please give 2-3 business days.',
                        style: Theme.of(context).textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      if (auth.employee == null && _status == null)
                        FilledButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          child: const Text('Back'),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
