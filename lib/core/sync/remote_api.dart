import 'package:supabase_flutter/supabase_flutter.dart';

/// What the sync engine needs from the server. Fakeable in tests.
abstract interface class RemoteApi {
  /// Signed-in user id, or null when signed out.
  String? get userId;

  Future<List<Map<String, dynamic>>> fetch(
    String table, {
    String? since,
    required List<String> orderBy,
    required int from,
    required int to,
  });

  Future<void> upsert(
    String table,
    List<Map<String, dynamic>> rows, {
    required String onConflict,
  });
}

class SupabaseRemote implements RemoteApi {
  SupabaseRemote(this._client);

  final SupabaseClient _client;

  @override
  String? get userId => _client.auth.currentUser?.id;

  @override
  Future<List<Map<String, dynamic>>> fetch(
    String table, {
    String? since,
    required List<String> orderBy,
    required int from,
    required int to,
  }) async {
    var filter = _client.from(table).select();
    if (since != null) filter = filter.gte('updated_at', since);
    PostgrestTransformBuilder<PostgrestList> query = filter;
    for (final column in orderBy) {
      query = query.order(column);
    }
    return await query.range(from, to);
  }

  @override
  Future<void> upsert(
    String table,
    List<Map<String, dynamic>> rows, {
    required String onConflict,
  }) async {
    await _client.from(table).upsert(rows, onConflict: onConflict);
  }
}
