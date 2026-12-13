import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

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

LazyDatabase _open() => LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      return NativeDatabase.createInBackground(
          File(p.join(dir.path, 'fitness.sqlite')));
    });
