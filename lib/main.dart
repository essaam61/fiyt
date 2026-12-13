import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/db/database.dart';
import 'core/providers.dart';
import 'core/sync/remote_api.dart';
import 'core/sync/sync_scheduler.dart';
import 'core/sync/sync_service.dart';

/// Optional Supabase: --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
/// Without them the app runs fully offline.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  final db = AppDatabase();
  final overrides = [databaseProvider.overrideWithValue(db)];

  if (url.isNotEmpty && anonKey.isNotEmpty) {
    await Supabase.initialize(url: url, publishableKey: anonKey);
    final scheduler =
        SyncScheduler(SyncService(db, SupabaseRemote(Supabase.instance.client)))
          ..start();
    overrides.add(syncRequestProvider.overrideWithValue(scheduler.requestSoon));
    // TODO: login screen, then override userIdProvider with the auth user id.
  }

  runApp(ProviderScope(overrides: overrides, child: const FitnessApp()));
}
