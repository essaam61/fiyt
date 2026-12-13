import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'database.g.dart'; // generated: dart run build_runner build

@DriftDatabase(tables: [
  Profiles, Targets, WeightLogs,
  Sports, MuscleGroups, MuscleHeads, Exercises, ExerciseMuscles,
  WorkoutSplits, SplitDays, UserPlans, PlanDays, PlanDayExercises,
  WorkoutSessions, SessionExercises, WorkoutSets, CardioLogs, HiitProtocols,
  DailySteps, Foods, Recipes, RecipeItems, MealSlots, FoodEntries, WaterLogs,
  SyncState,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_open());
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  /// Food diary for one day (ISO date), live-updating, soft-deleted rows hidden.
  Stream<List<FoodEntry>> watchDiary(String userId, String day) {
    final q = select(foodEntries)
      ..where((e) =>
          e.userId.equals(userId) & e.loggedOn.equals(day) & e.deletedAt.isNull())
      ..orderBy([(e) => OrderingTerm.asc(e.slotNo)]);
    return q.watch();
  }
}

/// Native SQLite on phones/desktop; SQLite compiled to WebAssembly in browsers.
/// On web, web/sqlite3.wasm and web/drift_worker.js must exist (the CI adds them).
QueryExecutor _open() => driftDatabase(
      name: 'fitness',
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
