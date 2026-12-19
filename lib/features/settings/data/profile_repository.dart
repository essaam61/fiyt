import 'package:drift/drift.dart';

import '../../../core/calc/calc.dart';
import '../../../core/db/database.dart';
import '../../../core/db/stamp.dart';

class ProfileRepository {
  ProfileRepository(this._db, this._userId, {this.onChanged});

  final AppDatabase _db;
  final String _userId;
  final void Function()? onChanged;

  Future<bool> exists() async {
    final row = await (_db.select(_db.profiles)
          ..where((p) => p.userId.equals(_userId) & p.deletedAt.isNull()))
        .getSingleOrNull();
    return row != null;
  }

  /// Newest calorie target effective on [day], live (null when none was set).
  Stream<int?> watchCalorieGoal(DateTime day) => _db
      .customSelect(
        'SELECT calories FROM targets WHERE user_id = ?1 AND deleted_at IS NULL '
        'AND calories IS NOT NULL AND effective_from <= ?2 '
        'ORDER BY effective_from DESC, updated_at DESC LIMIT 1',
        variables: [Variable.withString(_userId), Variable.withString(isoDay(day))],
        readsFrom: {_db.targets},
      )
      .watch()
      .map((rows) => rows.isEmpty ? null : (rows.first.data['calories'] as num).round());

  /// Creates or replaces the profile. bmi/bmr/tdee come from computeEnergyProfile.
  Future<void> saveProfile({
    required double heightCm,
    required double weightKg,
    required DateTime birthDate,
    required Sex sex,
    required ActivityLevel activity,
    required Goal goal,
    double? bodyFatPct,
    required EnergyProfile energy,
  }) async {
    await _db.into(_db.profiles).insertOnConflictUpdate(ProfilesCompanion.insert(
          userId: _userId,
          heightCm: heightCm,
          weightKg: weightKg,
          birthDate: isoDay(birthDate),
          sex: sex.name,
          activityLevel: activity.dbValue,
          bodyFatPct: Value(bodyFatPct),
          goal: Value(goal.name),
          bmi: Value(energy.bmi),
          bmrKcal: Value(energy.bmrKcal),
          tdeeKcal: Value(energy.tdeeKcal),
          updatedAt: Value(nowUtc()),
          dirty: const Value(true),
        ));
    onChanged?.call();
  }

  /// Adds a targets row effective from [from]; the newest value of each goal wins.
  Future<void> saveTargets({
    int? calories,
    int? waterMl,
    int? steps,
    DateTime? from,
  }) async {
    await _db.into(_db.targets).insert(TargetsCompanion.insert(
          id: newId(),
          userId: _userId,
          effectiveFrom: isoDay(from ?? DateTime.now()),
          calories: Value(calories),
          waterMl: Value(waterMl),
          steps: Value(steps),
          updatedAt: Value(nowUtc()),
          dirty: const Value(true),
        ));
    onChanged?.call();
  }
}
