import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

class StorageRepository {
  final String bucket;
  StorageRepository({this.bucket = 'profile-pics'});

  SupabaseClient get _client => Supabase.instance.client;

  Future<String> uploadBytes({
    required String path,
    required Uint8List bytes,
    String contentType = 'image/jpeg',
    FileOptions? fileOptions,
  }) async {
    await _client.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions:
              fileOptions ??
              FileOptions(contentType: contentType, upsert: true),
        );
    return path;
  }

  Future<void> remove(String path) async {
    await _client.storage.from(bucket).remove([path]);
  }

  String publicUrl(String path) {
    // If a full URL is already stored, return as-is to avoid double prefixing
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    return _client.storage.from(bucket).getPublicUrl(path);
  }

  Future<String> signedUrl(
    String path, {
    Duration expiresIn = const Duration(hours: 6),
  }) async {
    final res = await _client.storage
        .from(bucket)
        .createSignedUrl(path, expiresIn.inSeconds);
    return res;
  }
}
