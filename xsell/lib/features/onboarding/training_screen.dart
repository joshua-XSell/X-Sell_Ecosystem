import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../state/auth_provider.dart';

class TrainingScreen extends StatefulWidget {
  const TrainingScreen({super.key});

  @override
  State<TrainingScreen> createState() => _TrainingScreenState();
}

class _TrainingScreenState extends State<TrainingScreen> {
  int _step = 0;
  bool _loading = false;
  String? _error;

  SupabaseClient get _client => Supabase.instance.client;

  Future<void> _finish() async {
    final auth = context.read<AuthProvider>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ok = await _client.rpc('mark_training_complete');
      if (ok != true) {
        throw Exception('Failed to mark training complete');
      }
      await auth.refreshEmployee();
      if (!mounted) return;
      context.go('/');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = const [
      {'title': 'Video 1 (introduction to solar)', 'desc': '3-5 mins'},
      {'title': 'Video 2 (who to target)', 'desc': '3-5 mins'},
      {
        'title': 'Video 3 (info needed and what to do when you have a lead)',
        'desc': '3-5 mins',
      },
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Training')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  "Welcome to X-Sell Ventures, let's do it",
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  '1st things 1st. Training.',
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.separated(
                    itemCount: steps.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final done = i < _step;
                      final current = i == _step;
                      return Card(
                        child: ListTile(
                          leading: Icon(
                            done
                                ? Icons.check_circle
                                : current
                                ? Icons.play_circle_outline
                                : Icons.lock_outline,
                            color: done
                                ? Colors.green
                                : Theme.of(context).colorScheme.primary,
                          ),
                          title: Text(steps[i]['title'] as String),
                          subtitle: Text(steps[i]['desc'] as String),
                          trailing: done
                              ? const Text('Done')
                              : current
                              ? FilledButton(
                                  onPressed: _loading
                                      ? null
                                      : () => setState(() => _step++),
                                  child: const Text('Mark watched'),
                                )
                              : null,
                        ),
                      );
                    },
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: const TextStyle(color: Colors.redAccent),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 12),
                if (_step >= 3)
                  FilledButton(
                    onPressed: _loading ? null : _finish,
                    child: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Finish Training'),
                  ),
                if (_step >= 3) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Thank you, you are now trained and ready.\n\nNow you are eligible to make 60% of whatever we make\n\nWishing you the best of luck',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
