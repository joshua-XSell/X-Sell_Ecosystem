import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/employee_application.dart';

class EmployeeApplicationsRepository {
  SupabaseClient get _client => Supabase.instance.client;

  Future<EmployeeApplication?> getMine() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return null;
    final row = await _client
        .from('employee_applications')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    if (row == null) return null;
    return EmployeeApplication.fromMap(row);
  }

  Future<List<EmployeeApplication>> listPending() async {
    final rows = await _client
        .from('employee_applications')
        .select()
        .eq('status', 'pending')
        .order('created_at', ascending: false);
    return (rows as List)
        .map((e) => EmployeeApplication.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<EmployeeApplication> submit({
    required String firstName,
    required String lastName,
    int? age,
    bool? hasSalesExperience,
    int? salesExperienceYears,
    int? phoneContactsCount,
    bool? currentlyEmployed,
    String? currentEmployer,
    String? currentTitle,
    String? mobile,
    required String email,
    String? nationalIdPath,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('Not authenticated');
    }

    final body = {
      'user_id': userId,
      'first_name': firstName,
      'last_name': lastName,
      'age': age,
      'has_sales_experience': hasSalesExperience,
      'sales_experience_years': salesExperienceYears,
      'phone_contacts_count': phoneContactsCount,
      'currently_employed': currentlyEmployed,
      'current_employer': currentEmployer,
      'current_title': currentTitle,
      'mobile': mobile,
      'email': email,
      'national_id_path': nationalIdPath,
      'status': 'pending',
    }..removeWhere((k, v) => v == null || (v is String && v.isEmpty));

    final res = await _client
        .from('employee_applications')
        .upsert(body)
        .select()
        .single();

    return EmployeeApplication.fromMap(res);
  }

  Future<bool> approve(
    EmployeeApplication app, {
    required int reviewedById,
  }) async {
    try {
      await _client.from('employees').insert({
        'name': '${app.firstName} ${app.lastName}'.trim(),
        'title': app.currentTitle,
        'mobile': app.mobile,
        'email': app.email,
        'role': 'employee',
        'user_id': app.userId,
        'training_step': 0,
      });

      await _client
          .from('employee_applications')
          .update({
            'status': 'approved',
            'reviewed_by': reviewedById,
            'reviewed_at': DateTime.now().toIso8601String(),
          })
          .eq('id', app.id);

      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> reject(
    EmployeeApplication app, {
    required int reviewedById,
    String? reason,
  }) async {
    try {
      await _client
          .from('employee_applications')
          .update({
            'status': 'rejected',
            'reviewed_by': reviewedById,
            'reviewed_at': DateTime.now().toIso8601String(),
            'rejection_reason': reason,
          })
          .eq('id', app.id);
      return true;
    } catch (_) {
      return false;
    }
  }
}
