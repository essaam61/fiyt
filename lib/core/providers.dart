import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'db/database.dart';
import '../features/food/data/food_catalog_repository.dart';
import '../features/food/data/food_diary_repository.dart';
import '../features/food/data/water_repository.dart';
import '../features/home/data/home_repository.dart';
import '../features/progress/data/weight_repository.dart';
import '../features/settings/data/profile_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Replace with the signed-in Supabase user id once the login screen exists.
final userIdProvider = Provider<String>((ref) => 'local-dev-user');

/// Called after local writes; main.dart overrides it with SyncScheduler.requestSoon.
final syncRequestProvider = Provider<void Function()>((ref) => () {});

final foodDiaryRepositoryProvider = Provider((ref) => FoodDiaryRepository(
    ref.watch(databaseProvider), ref.watch(userIdProvider),
    onChanged: ref.watch(syncRequestProvider)));

final foodCatalogRepositoryProvider = Provider((ref) => FoodCatalogRepository(
    ref.watch(databaseProvider), ref.watch(userIdProvider),
    onChanged: ref.watch(syncRequestProvider)));

final waterRepositoryProvider = Provider((ref) => WaterRepository(
    ref.watch(databaseProvider), ref.watch(userIdProvider),
    onChanged: ref.watch(syncRequestProvider)));

final weightRepositoryProvider = Provider((ref) => WeightRepository(
    ref.watch(databaseProvider), ref.watch(userIdProvider),
    onChanged: ref.watch(syncRequestProvider)));

final profileRepositoryProvider = Provider((ref) => ProfileRepository(
    ref.watch(databaseProvider), ref.watch(userIdProvider),
    onChanged: ref.watch(syncRequestProvider)));

final homeRepositoryProvider =
    Provider((ref) => HomeRepository(ref.watch(databaseProvider)));

/// True once the user finished onboarding on this device.
final profileExistsProvider = FutureProvider<bool>(
    (ref) => ref.watch(profileRepositoryProvider).exists());
