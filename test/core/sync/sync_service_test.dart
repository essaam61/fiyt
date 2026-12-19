import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:fitness_app/core/db/database.dart';
import 'package:fitness_app/core/sync/remote_api.dart';
import 'package:fitness_app/core/sync/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeRemote implements RemoteApi {
  @override
  String? userId = 'u1';
  final tables = <String, List<Map<String, dynamic>>>{};
  final upserts = <String, List<Map<String, dynamic>>>{};

  @override
  Future<List<Map<String, dynamic>>> fetch(String table,
      {String? since, required List<String> orderBy, required int from, required int to}) async {
    final rows = (tables[table] ?? []).where((r) =>
        since == null ||
        !DateTime.parse(r['updated_at'] as String).isBefore(DateTime.parse(since)));
    return rows.skip(from).take(to - from + 1).toList();
  }

  @override
  Future<void> upsert(String table, List<Map<String, dynamic>> rows,
      {required String onConflict}) async {
    upserts.putIfAbsent(table, () => []).addAll(rows);
  }
}

const t11 = '2026-11-29T11:00:00.000Z';
const t12 = '2026-11-29T12:00:00.000Z';
const t13 = '2026-11-29T13:00:00.000Z';

void main() {
  late AppDatabase db;
  late FakeRemote remote;
  late SyncService sync;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    remote = FakeRemote();
    sync = SyncService(db, remote);
  });

  tearDown(() => db.close());

  Future<void> insertWater(String id, int ml, String updatedAt, {required int dirty}) =>
      db.customStatement(
        'INSERT INTO water_logs (id, user_id, logged_on, ml, created_at, updated_at, deleted_at, dirty) '
        'VALUES (?, ?, ?, ?, ?, ?, NULL, ?)',
        [id, 'u1', '2026-11-29', ml, updatedAt, updatedAt, dirty],
      );

  Future<Map<String, Object?>> water(String id) async =>
      (await db.customSelect('SELECT * FROM water_logs WHERE id = ?',
              variables: [Variable.withString(id)]).getSingle())
          .data;

  test('push sends dirty rows without the dirty flag, then marks them clean', () async {
    await insertWater('w1', 250, t12, dirty: 1);
    final report = await sync.sync();
    expect(report.pushed, 1);
    final sent = remote.upserts['water_logs']!.single;
    expect(sent['ml'], 250);
    expect(sent.containsKey('dirty'), isFalse);
    expect((await water('w1'))['dirty'], 0);
  });

  test('pull inserts server rows and saves the cursor', () async {
    remote.tables['sports'] = [
      {'id': 's1', 'name': 'Bodybuilding', 'created_at': t11, 'updated_at': t11, 'deleted_at': null},
    ];
    final report = await sync.sync();
    expect(report.pulled, 1);
    final row = await db.customSelect('SELECT name FROM sports').getSingle();
    expect(row.read<String>('name'), 'Bodybuilding');
    final cursor = await db.customSelect(
        "SELECT last_pulled_at FROM sync_state WHERE entity = 'sports'").getSingle();
    expect(cursor.read<String>('last_pulled_at'), t11);
  });

  test('bool and array columns convert in both directions', () async {
    remote.tables['split_days'] = [
      {
        'id': 'd1', 'split_id': 'sp', 'day_index': 1, 'label': 'Push', 'is_rest': false,
        'muscle_group_ids': ['a', 'b'], 'created_at': t11, 'updated_at': t11, 'deleted_at': null,
      },
    ];
    await sync.sync();
    final local = (await db.customSelect('SELECT is_rest, muscle_group_ids FROM split_days').getSingle()).data;
    expect(local['is_rest'], 0);
    expect(local['muscle_group_ids'], '["a","b"]');

    await db.customStatement(
      'INSERT INTO plan_days (id, user_id, plan_id, weekday, label, is_rest, muscle_group_ids, created_at, updated_at, deleted_at, dirty) '
      "VALUES ('p1', 'u1', 'plan', 2, 'Rest', 1, '[\"a\"]', ?, ?, NULL, 1)",
      [t12, t12],
    );
    await sync.sync();
    final sent = remote.upserts['plan_days']!.single;
    expect(sent['is_rest'], true);
    expect(sent['muscle_group_ids'], ['a']);
  });

  test('a newer dirty local row is not overwritten by an older server row', () async {
    await insertWater('w1', 300, t12, dirty: 1);
    remote.tables['water_logs'] = [
      {'id': 'w1', 'user_id': 'u1', 'logged_on': '2026-11-29', 'ml': 250,
       'created_at': t11, 'updated_at': t11, 'deleted_at': null},
    ];
    final report = await sync.sync(push: false);
    expect(report.skippedConflicts, 1);
    expect((await water('w1'))['ml'], 300);
  });

  test('a newer server row replaces the local row', () async {
    await insertWater('w1', 300, t12, dirty: 1);
    remote.tables['water_logs'] = [
      {'id': 'w1', 'user_id': 'u1', 'logged_on': '2026-11-29', 'ml': 500,
       'created_at': t11, 'updated_at': t13, 'deleted_at': null},
    ];
    await sync.sync(push: false);
    final row = await water('w1');
    expect(row['ml'], 500);
    expect(row['dirty'], 0);
  });

  test('signed-out users cannot sync', () async {
    remote.userId = null;
    expect(sync.sync(), throwsStateError);
  });

  test('pulling rows notifies live queries so the UI refreshes', () async {
    final counts = <int>[];
    final sub = db.select(db.sports).watch().listen((rows) => counts.add(rows.length));
    await pumpEventQueue();
    remote.tables['sports'] = [
      {'id': 's1', 'name': 'Bodybuilding', 'created_at': t11, 'updated_at': t11, 'deleted_at': null},
    ];
    await sync.sync();
    await pumpEventQueue();
    expect(counts.last, 1);
    await sub.cancel();
  });
}
