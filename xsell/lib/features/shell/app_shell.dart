import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/auth_provider.dart';
import '../profile/profile_screen.dart';
import '../clients/client_list_screen.dart';
import '../control/control_center_screen.dart';
import '../stats/stats_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.isAdmin;
    final canSeeStats = auth.hasPermission('can_manage_sitaty');
    final trained = auth.isTrained;

    final tabs = <Widget>[
      const ProfileScreen(),
      trained ? const ClientListScreen() : const _TrainingRequiredTab(),
      if (isAdmin) const ControlCenterScreen() else const _DisabledTab(),
      if (canSeeStats) const StatsScreen() else const _DisabledTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('X-Sell Portal'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => context.read<AuthProvider>().logout(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(child: tabs[_index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            label: 'Clients',
          ),
          NavigationDestination(icon: Icon(Icons.tune), label: 'Control'),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            label: 'Stats',
          ),
        ],
      ),
    );
  }
}

class _DisabledTab extends StatelessWidget {
  const _DisabledTab();
  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Admin only area'));
  }
}

class _TrainingRequiredTab extends StatelessWidget {
  const _TrainingRequiredTab();
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Complete training to access the lead form.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
