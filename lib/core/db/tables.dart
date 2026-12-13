// Local Drift tables mirroring supabase fitness_schema.sql.
// Column names are snake_case like Supabase, so rows map 1:1 when syncing.
// Dates are ISO text ('2026-11-27') to avoid timezone surprises.
import 'package:drift/drift.dart';

mixin UuidKey on Table {
  TextColumn get id => text()(); // uuid generated on the client
  @override
  Set<Column> get primaryKey => {id};
}

mixin Sync on Table {
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// True while the row has local changes that were not pushed yet.
  BoolColumn get dirty => boolean().withDefault(const Constant(false))();
}

// ---- user & targets
class Profiles extends Table with Sync {
  TextColumn get userId => text()();
  RealColumn get heightCm => real()();
  RealColumn get weightKg => real()();
  TextColumn get birthDate => text()();
  TextColumn get sex => text()();
  TextColumn get activityLevel => text()();
  RealColumn get bodyFatPct => real().nullable()();
  TextColumn get goal => text().withDefault(const Constant('maintain'))();
  TextColumn get units => text().withDefault(const Constant('metric'))();
  RealColumn get bmi => real().nullable()();
  IntColumn get bmrKcal => integer().nullable()();
  IntColumn get tdeeKcal => integer().nullable()();
  @override
  Set<Column> get primaryKey => {userId};
}

class Targets extends Table with UuidKey, Sync {
  TextColumn get userId => text()();
  IntColumn get calories => integer().nullable()();
  IntColumn get proteinG => integer().nullable()();
  IntColumn get carbsG => integer().nullable()();
  IntColumn get fatG => integer().nullable()();
  IntColumn get waterMl => integer().nullable()();
  IntColumn get steps => integer().nullable()();
  TextColumn get effectiveFrom => text()();
}

class WeightLogs extends Table with UuidKey, Sync {
  TextColumn get userId => text()();
  TextColumn get loggedOn => text()();
  RealColumn get weightKg => real()();
}

// ---- catalog (read-only cache of the server catalog)
class Sports extends Table with UuidKey, Sync {
  TextColumn get name => text()();
}

class MuscleGroups extends Table with UuidKey, Sync {
  TextColumn get name => text()();
}

class MuscleHeads extends Table with UuidKey, Sync {
  TextColumn get muscleGroupId => text()();
  TextColumn get name => text()();
}

class Exercises extends Table with UuidKey, Sync {
  TextColumn get name => text()();
  TextColumn get sportId => text().nullable()();
  TextColumn get equipment => text().nullable()();
  TextColumn get videoUrl => text().nullable()();
  TextColumn get ownerId => text().nullable()(); // null = global
}

class ExerciseMuscles extends Table with Sync {
  TextColumn get exerciseId => text()();
  TextColumn get muscleHeadId => text()();
  TextColumn get role => text().withDefault(const Constant('primary'))();
  @override
  Set<Column> get primaryKey => {exerciseId, muscleHeadId};
}

class WorkoutSplits extends Table with UuidKey, Sync {
  TextColumn get name => text()();
  IntColumn get daysPerWeekMin => integer()();
  IntColumn get daysPerWeekMax => integer()();
  TextColumn get description => text().nullable()();
}

class SplitDays extends Table with UuidKey, Sync {
  TextColumn get splitId => text()();
  IntColumn get dayIndex => integer()();
  TextColumn get label => text()();
  BoolColumn get isRest => boolean().withDefault(const Constant(false))();
  TextColumn get muscleGroupIds => text().withDefault(const Constant('[]'))(); // JSON array
}

// ---- weekly plan
class UserPlans extends Table with UuidKey, Sync {
  TextColumn get userId => text()();
  TextColumn get splitId => text().nullable()();
  TextColumn get name => text().nullable()();
  TextColumn get startDate => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

class PlanDays extends Table with UuidKey, Sync {
  TextColumn get userId => text()();
  TextColumn get planId => text()();
  IntColumn get weekday => integer()(); // 1 = Monday ... 7 = Sunday
  TextColumn get label => text()();
  BoolColumn get isRest => boolean().withDefault(const Constant(false))();
  TextColumn get muscleGroupIds => text().withDefault(const Constant('[]'))();
}

class PlanDayExercises extends Table with UuidKey, Sync {
  TextColumn get userId => text()();
  TextColumn get planDayId => text()();
  TextColumn get exerciseId => text()();
  IntColumn get position => integer()();
  IntColumn get targetSets => integer().nullable()();
  IntColumn get repMin => integer().nullable()();
  IntColumn get repMax => integer().nullable()();
}

// ---- workout logging
class WorkoutSessions extends Table with UuidKey, Sync {
  TextColumn get userId => text()();
  TextColumn get planDayId => text().nullable()();
  TextColumn get performedOn => text()();
  TextColumn get name => text().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get durationMin => integer().nullable()();
}

class SessionExercises extends Table with UuidKey, Sync {
  TextColumn get userId => text()();
  TextColumn get sessionId => text()();
  TextColumn get exerciseId => text()();
  IntColumn get position => integer()();
}

class WorkoutSets extends Table with UuidKey, Sync {
  @override
  String get tableName => 'sets';
  TextColumn get userId => text()();
  TextColumn get sessionExerciseId => text()();
  IntColumn get setNo => integer()();
  IntColumn get reps => integer().nullable()();
  RealColumn get weightKg => real().nullable()();
  RealColumn get rpe => real().nullable()();
  BoolColumn get isWarmup => boolean().withDefault(const Constant(false))();
  BoolColumn get isPr => boolean().withDefault(const Constant(false))();
}

class CardioLogs extends Table with UuidKey, Sync {
  TextColumn get userId => text()();
  TextColumn get performedOn => text()();
  TextColumn get kind => text()(); // cardio | hiit
  TextColumn get activity => text()();
  IntColumn get durationSec => integer().nullable()();
  IntColumn get reps => integer().nullable()();
  IntColumn get distanceM => integer().nullable()();
  TextColumn get intensity => text().nullable()();
}

class HiitProtocols extends Table with UuidKey, Sync {
  TextColumn get userId => text()();
  TextColumn get name => text()();
  IntColumn get workSec => integer()();
  IntColumn get restSec => integer()();
  IntColumn get rounds => integer()();
}

class DailySteps extends Table with Sync {
  TextColumn get userId => text()();
  TextColumn get day => text()();
  IntColumn get steps => integer()();
  TextColumn get source => text().withDefault(const Constant('manual'))();
  @override
  Set<Column> get primaryKey => {userId, day};
}

// ---- food
class Foods extends Table with UuidKey, Sync {
  TextColumn get name => text()();
  TextColumn get brand => text().nullable()(); // null = Generic
  TextColumn get barcode => text().nullable()();
  RealColumn get servingG => real().withDefault(const Constant(100))();
  RealColumn get calories => real()();
  RealColumn get proteinG => real().withDefault(const Constant(0))();
  RealColumn get carbsG => real().withDefault(const Constant(0))();
  RealColumn get fatG => real().withDefault(const Constant(0))();
  TextColumn get ownerId => text().nullable()();
}

class Recipes extends Table with UuidKey, Sync {
  TextColumn get userId => text()();
  TextColumn get name => text()();
  RealColumn get servings => real().withDefault(const Constant(1))();
}

class RecipeItems extends Table with UuidKey, Sync {
  TextColumn get userId => text()();
  TextColumn get recipeId => text()();
  TextColumn get foodId => text()();
  RealColumn get quantityG => real()();
}

class MealSlots extends Table with Sync {
  TextColumn get userId => text()();
  IntColumn get slotNo => integer()(); // 1..8
  TextColumn get name => text()();
  @override
  Set<Column> get primaryKey => {userId, slotNo};
}

class FoodEntries extends Table with UuidKey, Sync {
  TextColumn get userId => text()();
  TextColumn get loggedOn => text()();
  IntColumn get slotNo => integer()();
  TextColumn get foodId => text().nullable()();
  TextColumn get recipeId => text().nullable()();
  TextColumn get label => text().nullable()();
  RealColumn get quantity => real().withDefault(const Constant(1))();
  RealColumn get calories => real()(); // snapshot values
  RealColumn get proteinG => real().nullable()();
  RealColumn get carbsG => real().nullable()();
  RealColumn get fatG => real().nullable()();
  TextColumn get source => text()(); // search | barcode | meal_scan | quick_add
}

class WaterLogs extends Table with UuidKey, Sync {
  TextColumn get userId => text()();
  TextColumn get loggedOn => text()();
  IntColumn get ml => integer()();
}

/// Per-table pull cursor for incremental sync (not mirrored on the server).
class SyncState extends Table {
  TextColumn get entity => text()();
  DateTimeColumn get lastPulledAt => dateTime().nullable()();
  @override
  Set<Column> get primaryKey => {entity};
}
