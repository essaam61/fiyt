/// One local table that syncs with the Supabase table of the same name.
class SyncEntity {
  const SyncEntity(
    this.table,
    this.pk, {
    this.pushes = true,
    this.boolColumns = const {},
    this.arrayColumns = const {},
    this.skipOnPush = const {},
  });

  final String table;
  final List<String> pk;

  /// false = server-owned catalog, pulled only.
  final bool pushes;

  /// SQLite 0/1 <-> Postgres boolean.
  final Set<String> boolColumns;

  /// JSON text locally <-> Postgres array (e.g. uuid[]).
  final Set<String> arrayColumns;

  /// Columns the server computes (generated columns) and must not be written.
  final Set<String> skipOnPush;
}

/// Order matters for pushing: parents before children (server has foreign keys).
const syncEntities = <SyncEntity>[
  // ---- catalog, pull only
  SyncEntity('sports', ['id'], pushes: false),
  SyncEntity('muscle_groups', ['id'], pushes: false),
  SyncEntity('muscle_heads', ['id'], pushes: false),
  SyncEntity('workout_splits', ['id'], pushes: false),
  SyncEntity('split_days', ['id'],
      pushes: false, boolColumns: {'is_rest'}, arrayColumns: {'muscle_group_ids'}),
  // ---- two-way
  SyncEntity('profiles', ['user_id'], skipOnPush: {'bmi'}),
  SyncEntity('targets', ['id']),
  SyncEntity('weight_logs', ['id']),
  SyncEntity('exercises', ['id']), // custom exercises (owner_id = me); global ones arrive via pull
  SyncEntity('exercise_muscles', ['exercise_id', 'muscle_head_id']), // only rows of my custom exercises are dirty
  SyncEntity('foods', ['id']), // custom foods; global ones arrive via pull
  SyncEntity('user_plans', ['id'], boolColumns: {'is_active'}),
  SyncEntity('plan_days', ['id'],
      boolColumns: {'is_rest'}, arrayColumns: {'muscle_group_ids'}),
  SyncEntity('plan_day_exercises', ['id']),
  SyncEntity('workout_sessions', ['id']),
  SyncEntity('session_exercises', ['id']),
  SyncEntity('sets', ['id'], boolColumns: {'is_warmup', 'is_pr'}),
  SyncEntity('cardio_logs', ['id']),
  SyncEntity('hiit_protocols', ['id']),
  SyncEntity('daily_steps', ['user_id', 'day']),
  SyncEntity('recipes', ['id']),
  SyncEntity('recipe_items', ['id']),
  SyncEntity('meal_slots', ['user_id', 'slot_no']),
  SyncEntity('food_entries', ['id']),
  SyncEntity('water_logs', ['id']),
];
