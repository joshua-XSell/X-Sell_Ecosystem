import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'core/supabase_keys.dart';
import 'core/theme.dart';
import 'data/supabase/supabase_service.dart';
import 'state/auth_provider.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/forgot_password_screen.dart';
import 'features/auth/no_access_screen.dart';
import 'features/shell/app_shell.dart';
import 'features/clients/client_form_screen.dart';
import 'features/onboarding/ready_screen.dart';
import 'features/onboarding/lets_go_screen.dart';
import 'features/onboarding/apply_form_screen.dart';
import 'features/onboarding/application_status_screen.dart';
import 'features/onboarding/training_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize(
    url: SupabaseKeys.url,
    anonKey: SupabaseKeys.anonKey,
  );
  runApp(const XSellApp());
}

class XSellApp extends StatelessWidget {
  const XSellApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..bootstrap()),
      ],
      child: Builder(
        builder: (context) {
          final auth = context.watch<AuthProvider>();

          final router = GoRouter(
            debugLogDiagnostics: false,
            refreshListenable: auth,
            initialLocation: '/',
            redirect: (ctx, state) {
              final loggedIn = auth.isAuthenticated;
              final loggingIn = state.matchedLocation == '/login';
              final inPasswordReset =
                  state.matchedLocation == '/forgot-password';
              final inNoAccess = state.matchedLocation == '/no-access';
              final inApplyFlow = state.matchedLocation.startsWith('/apply');
              final inApplicationStatus =
                  state.matchedLocation == '/application-status';
              final inTraining = state.matchedLocation == '/training';
              final hasEmployee = auth.employee != null;
              final inPasswordRecovery = auth.inPasswordRecovery;

              if (inPasswordRecovery && !inPasswordReset) {
                return '/forgot-password';
              }

              if (!loggedIn) {
                if (loggingIn || inPasswordReset || inApplyFlow) return null;
                if (inApplicationStatus || inTraining) return '/login';
                return '/login';
              }

              if (loggedIn && !hasEmployee) {
                if (inApplyFlow || inApplicationStatus || inPasswordReset) {
                  return null;
                }
                if (inNoAccess) return '/application-status';
                return '/application-status';
              }

              if (loggedIn && hasEmployee && !auth.isTrained) {
                if (!inTraining) return '/training';
                return null;
              }

              if (loggedIn && inTraining && auth.isTrained) return '/';

              if (loggedIn && inNoAccess && hasEmployee) return '/';

              if (loggedIn && loggingIn) return '/';
              if (loggedIn && loggingIn) return '/';
              return null;
            },
            routes: [
              GoRoute(path: '/', builder: (ctx, st) => const AppShell()),
              GoRoute(
                path: '/login',
                builder: (ctx, st) => const LoginScreen(),
              ),
              GoRoute(
                path: '/forgot-password',
                builder: (ctx, st) => const ForgotPasswordScreen(),
              ),
              GoRoute(
                path: '/no-access',
                builder: (ctx, st) => const NoAccessScreen(),
              ),
              GoRoute(
                path: '/apply',
                builder: (ctx, st) => const ReadyScreen(),
              ),
              GoRoute(
                path: '/apply/lets-go',
                builder: (ctx, st) => const LetsGoScreen(),
              ),
              GoRoute(
                path: '/apply/form',
                builder: (ctx, st) => const ApplyFormScreen(),
              ),
              GoRoute(
                path: '/application-status',
                builder: (ctx, st) => const ApplicationStatusScreen(),
              ),
              GoRoute(
                path: '/training',
                builder: (ctx, st) => const TrainingScreen(),
              ),
              GoRoute(
                path: '/clients/new',
                builder: (ctx, st) => const ClientFormScreen(),
              ),
              GoRoute(
                path: '/clients/:id',
                builder: (ctx, st) => ClientFormScreen(
                  clientId: int.tryParse(st.pathParameters['id'] ?? ''),
                ),
              ),
            ],
          );

          return MaterialApp.router(
            title: 'X-Sell Portal',
            theme: AppTheme.light,
            routerConfig: router,
          );
        },
      ),
    );
  }
}
