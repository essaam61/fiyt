import 'package:drift/drift.dart';

import '../../../core/db/database.dart';
import '../../../core/db/stamp.dart';
import '../domain/home_summary.dart';

class HomeRepository {
  HomeRepository(this._db);

  final AppDatabase _db;

  static String _goal(String column) => '''
(SELECT $column FROM targets WHERE user_id = ?1 AND deleted_at IS NULL
   AND $column IS NOT NULL AND effective_from <= ?2
   ORDER BY effective_from DESC, updated_at DESC LIMIT 1)''';

  /// Everything the Home screen shows, as one live query.
  Stream<HomeSummary> watchSummary(String userId, DateTime day) {
    final sql = '''
SELECT
  (SELECT COALESCE(SUM(calories), 0) FROM food_entries
     WHERE user_id = ?1 AND logged_on = ?2 AND deleted_at IS NULL) AS calories_eaten,
  ${_goal('calories')} AS calories_goal,
  (SELECT steps FROM daily_steps WHERE user_id = ?1 AND day = ?2 AND deleted_at IS NULL) AS steps,
  ${_goal('steps')} AS steps_goal,
  (SELECT COALESCE(SUM(ml), 0) FROM water_logs
     WHERE user_id = ?1 AND logged_on = ?2 AND deleted_at IS NULL) AS water_ml,
  ${_goal('water_ml')} AS water_goal,
  (SELECT weight_kg FROM weight_logs WHERE user_id = ?1 AND deleted_at IS NULL
     ORDER BY logged_on DESC LIMIT 1) AS weight_kg,
  pd.label AS workout_label,
  pd.is_rest AS workout_is_rest,
  (SELECT COUNT(*) FROM plan_day_exercises x
     WHERE x.plan_day_id = pd.id AND x.deleted_at IS NULL) AS workout_exercises,
  (SELECT e.name || ' · ' || s.weight_kg || ' kg × ' || s.reps
     FROM sets s
     JOIN session_exercises se ON se.id = s.session_exercise_id
     JOIN exercises e ON e.id = se.exercise_id
     WHERE s.user_id = ?1 AND s.is_pr = 1 AND s.deleted_at IS NULL
     ORDER BY s.updated_at DESC LIMIT 1) AS latest_pr
FROM (SELECT 1) AS one
LEFT JOIN (
  SELECT d.id, d.label, d.is_rest
  FROM plan_days d JOIN user_plans p ON p.id = d.plan_id
  WHERE p.user_id = ?1 AND p.is_active = 1 AND p.deleted_at IS NULL
    AND d.deleted_at IS NULL AND d.weekday = ?3
  LIMIT 1) AS pd ON 1 = 1''';

    return _db
        .customSelect(
          sql,
          variables: [
            Variable.withString(userId),
            Variable.withString(isoDay(day)),
            Variable.withInt(day.weekday),
          ],
          readsFrom: {
            _db.foodEntries, _db.targets, _db.dailySteps, _db.waterLogs,
            _db.weightLogs, _db.planDays, _db.userPlans, _db.planDayExercises,
            _db.workoutSets, _db.sessionExercises, _db.exercises,
          },
        )
        .watchSingle()
        .map(_map);
  }

  static int? _int(Object? v) => v == null ? null : (v as num).round();

  HomeSummary _map(QueryRow r) {
    final d = r.data;
    return HomeSummary(
      workoutLabel: d['workout_label'] as String?,
      isRestDay: d['workout_is_rest'] == 1,
      workoutExercises: _int(d['workout_exercises']) ?? 0,
      caloriesEaten: _int(d['calories_eaten']) ?? 0,
      caloriesGoal: _int(d['calories_goal']),
      steps: _int(d['steps']) ?? 0,
      stepsGoal: _int(d['steps_goal']),
      waterMl: _int(d['water_ml']) ?? 0,
      waterGoalMl: _int(d['water_goal']),
      latestPr: d['latest_pr'] as String?,
      bodyWeightKg: (d['weight_kg'] as num?)?.toDouble(),
    );
  }
}
