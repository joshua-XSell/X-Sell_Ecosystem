import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/client.dart';

class ClientRepository {
  SupabaseClient get _client => Supabase.instance.client;

  Future<List<ClientModel>> listAll() async {
    final rows = await _client.from('clients').select().order('created_at');
    return (rows as List)
        .map((e) => ClientModel.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<ClientModel?> getById(int id) async {
    final data = await _client
        .from('clients')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (data == null) return null;
    return ClientModel.fromMap(data);
  }

  Future<ClientModel> upsert(Map<String, dynamic> body) async {
    final resp = await _client.from('clients').upsert(body).select().single();
    return ClientModel.fromMap(resp);
  }

  Future<void> delete(int id) async {
    await _client.from('clients').delete().eq('id', id);
  }
}
