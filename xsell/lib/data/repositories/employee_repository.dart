import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/employee.dart';

class EmployeeRepository {
  SupabaseClient get _client => Supabase.instance.client;

  Future<Employee?> getByUserId(String userId) async {
    final data = await _client
        .from('employees')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    if (data == null) return null;
    return Employee.fromMap(data);
  }

  Future<Employee?> getById(int id) async {
    final data = await _client
        .from('employees')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (data == null) return null;
    return Employee.fromMap(data);
  }

  Future<Employee> upsert(Employee employee) async {
    final resp = await _client
        .from('employees')
        .upsert(employee.toMap())
        .select()
        .single();
    return Employee.fromMap(resp);
  }

  Future<List<Employee>> listAll() async {
    final rows = await _client.from('employees').select().order('name');
    return (rows as List)
        .map((e) => Employee.fromMap(e as Map<String, dynamic>))
        .toList();
  }
}
