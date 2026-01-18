import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/employee_permissions.dart';

class EmployeePermissionsRepository {
  SupabaseClient get _client => Supabase.instance.client;

  Future<EmployeePermissions?> getForEmployee(int employeeId) async {
    try {
      final data = await _client
          .from('employee_permissions')
          .select()
          .eq('employee_id', employeeId)
          .maybeSingle();
      if (data == null) return null;

      return EmployeePermissions.fromMap(data);
    } on PostgrestException catch (_) {
      // Likely RLS denial or other PostgREST error; treat as no row so UI can proceed.
      return null;
    } catch (_) {
      // Any other error, fail safe
      return null;
    }
  }

  Future<EmployeePermissions> upsert(EmployeePermissions perms) async {
    // Avoid requiring SELECT permission by not calling .select() after upsert.
    await _client.from('employee_permissions').upsert(perms.toMap());
    return perms;
  }

  Future<List<String>> getFlagKeys() async {
    // Prefer server-side introspection via RPC to avoid RLS/data-shape issues
    try {
      final res = await _client.rpc('get_bool_permission_keys');
      if (res is List) {
        final list = res
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList();
        if (list.isNotEmpty) return list;
      }
    } catch (_) {
      // ignore and fallback below
    }

    // Fallback: infer from sample rows (works if at least one row is visible)
    try {
      final rows = await _client
          .from('employee_permissions')
          .select()
          .limit(50);
      final list = List<Map<String, dynamic>>.from(rows as List);
      const reserved = {
        'id',
        'employee_id',
        'granted_by',
        'granted_at',
        'created_at',
        'updated_at',
      };
      final keys = <String>{};
      for (final row in list) {
        row.forEach((k, v) {
          if (reserved.contains(k)) return;
          if (v is bool) keys.add(k);
        });
      }
      keys.add('can_manage_sitaty');
      final result = keys.toList()..sort();
      return result;
    } catch (_) {
      // final fallback
      return ['can_manage_sitaty'];
    }
  }
}
