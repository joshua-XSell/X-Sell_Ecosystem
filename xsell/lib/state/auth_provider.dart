import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase/supabase_service.dart';
import '../data/models/employee.dart';
import '../data/models/employee_permissions.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/employee_repository.dart';
import '../data/repositories/employee_permissions_repository.dart';

class AuthProvider extends ChangeNotifier {
  final _authRepo = AuthRepository();
  final _employeeRepo = EmployeeRepository();
  final _permsRepo = EmployeePermissionsRepository();

  Session? _session;
  Employee? _employee;
  EmployeePermissions? _permissions;
  bool _inPasswordRecovery = false;

  bool get isAuthenticated => _session != null;
  bool get inPasswordRecovery => _inPasswordRecovery;
  Employee? get employee => _employee;
  bool get isAdmin => _employee?.role?.trim().toLowerCase() == 'admin';
  bool get isTrained => isAdmin || ((_employee?.trainingStep ?? 0) >= 3);
  Map<String, bool> get permissions => _permissions?.flags ?? const {};

  bool hasPermission(String key) {
    if (isAdmin) return true; // admins bypass
    return permissions[key] == true;
  }

  Future<void> bootstrap() async {
    if (!SupabaseService.isInitialized) return;
    _session = Supabase.instance.client.auth.currentSession;
    if (_session != null) {
      await _loadEmployee();
    }
    // Listen for auth state changes
    Supabase.instance.client.auth.onAuthStateChange.listen((event) async {
      if (event.event == AuthChangeEvent.passwordRecovery) {
        _inPasswordRecovery = true;
      } else if (event.event == AuthChangeEvent.signedOut) {
        _inPasswordRecovery = false;
      }
      _session = event.session;
      if (_session != null) {
        await _loadEmployee();
      } else {
        _employee = null;
      }
      notifyListeners();
    });
    notifyListeners();
  }

  Future<void> _loadEmployee() async {
    final userId = _session?.user.id;
    if (userId == null) return;
    _employee = await _employeeRepo.getByUserId(userId);
    await _loadPermissions();
    notifyListeners();
  }

  Future<void> _loadPermissions() async {
    final empId = _employee?.id;
    if (empId == null) {
      _permissions = null;
      return;
    }
    try {
      _permissions = await _permsRepo.getForEmployee(empId);
    } catch (_) {
      // If RLS/policies are not set yet, avoid crashing and default to no flags.
      _permissions = null;
    }
  }

  Future<void> login(String email, String password) async {
    final session = await _authRepo.signIn(email: email, password: password);
    _session = session;
    await _loadEmployee();
    notifyListeners();
  }

  Future<void> logout() async {
    await _authRepo.signOut();
    _session = null;
    _employee = null;
    notifyListeners();
  }

  Future<void> refreshEmployee() async {
    if (_session?.user.id == null) return;
    await _loadEmployee();
  }
}
