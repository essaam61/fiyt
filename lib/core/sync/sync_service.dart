// Offline-first sync between the local Drift database and Supabase.
//
// Rules
// - Writes go to SQLite first with dirty = 1 and updated_at = now (UTC).
// - sync() pushes dirty rows (parents first), then pulls rows changed on the
//   server since the last cursor.
// - Conflicts: last write wins by updated_at. A pulled row never overwrites a
//   dirty local row that is newer than it.
// - Deletes are soft (deleted_at); the UI hides rows where deleted_at is set.
// - The pull cursor is the server's own updated_at, so client clocks don't matter.
import 'dart:convert';

import 'package:drift/drift.dart';

import '../db/database.dart';
import 'remote_api.dart';
import 'sync_entities.dart';

class SyncReport {
  int pushed = 0;
  int pulled = 0;
  int skippedConflicts = 0;
}

class SyncService {
  SyncService(this._db, this._remote, {this.pageSize = 500});

  final AppDatabase _db;
  final RemoteApi _remote;
  final int pageSize;

  bool _running = false;
  final Map<String, Set<String>> _columnCache = {};

  /// Safe to call often (app start, login, network back, after writes).
  /// A second call while one is running returns an empty report.
  Future<SyncReport> sync({bool push = true}) async {
    final report = SyncReport();
    if (_running) return report;
    if (_remote.userId == null) throw StateError('Sign in before syncing.');
    _running = true;
    try {
      if (push) {
        for (final e in syncEntities.where((e) => e.pushes)) {
          report.pushed += await _push(e);
        }
      }
      for (final e in syncEntities) {
        await _pull(e, report);
      }
    } finally {
      _running = false;
    }
    return report;
  }

  // ---------------------------------------------------------------- push

  Future<int> _push(SyncEntity e) async {
    var total = 0;
    // Rows edited during a push stay dirty and are sent on the next pass.
    for (var pass = 0; pass < 20; pass++) {
      final rows = await _db
          .customSelect('SELECT * FROM ${e.table} WHERE dirty = 1 LIMIT $pageSize')
          .get();
      if (rows.isEmpty) break;
      final batch = [for (final r in rows) r.data];
      await _remote.upsert(
        e.table,
        [for (final d in batch) _toRemote(e, d)],
        onConflict: e.pk.join(','),
      );
      for (final d in batch) {
        await _markClean(e, d);
      }
      total += batch.length;
    }
    return total;
  }

  Map<String, dynamic> _toRemote(SyncEntity e, Map<String, dynamic> row) {
    final out = <String, dynamic>{};
    row.forEach((key, value) {
      if (key == 'dirty' || e.skipOnPush.contains(key)) return;
      if (e.boolColumns.contains(key) && value != null) {
        out[key] = value == 1 || value == true;
      } else if (e.arrayColumns.contains(key) && value is String) {
        out[key] = jsonDecode(value);
      } else {
        out[key] = value;
      }
    });
    return out;
  }

  Future<void> _markClean(SyncEntity e, Map<String, dynamic> row) {
    final where = e.pk.map((c) => '$c = ?').join(' AND ');
    return _db.customStatement(
      'UPDATE ${e.table} SET dirty = 0 WHERE $where AND updated_at = ?',
      [for (final c in e.pk) row[c], row['updated_at']],
    );
  }

  // ---------------------------------------------------------------- pull

  Future<void> _pull(SyncEntity e, SyncReport report) async {
    final columns = await _columns(e.table);
    final since = await _cursor(e.table);
    final pulledBefore = report.pulled;
    String? newest = since;
    var offset = 0;
    while (true) {
      final rows = await _remote.fetch(
        e.table,
        since: since,
        orderBy: ['updated_at', e.pk.first],
        from: offset,
        to: offset + pageSize - 1,
      );
      for (final row in rows) {
        await _applyRemote(e, row, columns, report);
        final u = row['updated_at'] as String?;
        if (u != null && (newest == null || DateTime.parse(u).isAfter(DateTime.parse(newest)))) {
          newest = u;
        }
      }
      if (rows.length < pageSize) break;
      offset += pageSize;
    }
    if (newest != null && newest != since) await _saveCursor(e.table, newest);
    // Raw SQL does not tell Drift what changed, so tell live queries (the UI streams).
    if (report.pulled > pulledBefore) _db.notifyUpdates({TableUpdate(e.table)});
  }

  Future<void> _applyRemote(
    SyncEntity e,
    Map<String, dynamic> row,
    Set<String> columns,
    SyncReport report,
  ) async {
    final where = e.pk.map((c) => '$c = ?').join(' AND ');
    final local = await _db.customSelect(
      'SELECT dirty, updated_at FROM ${e.table} WHERE $where',
      variables: [for (final c in e.pk) _v(row[c])],
    ).getSingleOrNull();

    if (local != null && local.read<int>('dirty') == 1) {
      final localTime = DateTime.parse(local.read<String>('updated_at'));
      final remoteTime = DateTime.parse(row['updated_at'] as String);
      if (localTime.isAfter(remoteTime)) {
        report.skippedConflicts++;
        return;
      }
    }

    final keys = row.keys.where(columns.contains).toList();
    final values = [for (final k in keys) _toLocal(e, k, row[k])];
    final updates = keys
        .where((k) => !e.pk.contains(k))
        .map((k) => '$k = excluded.$k')
        .join(', ');
    await _db.customStatement(
      'INSERT INTO ${e.table} (${keys.join(', ')}, dirty) '
      'VALUES (${List.filled(keys.length + 1, '?').join(', ')}) '
      'ON CONFLICT(${e.pk.join(', ')}) DO UPDATE SET $updates, dirty = 0',
      [...values, 0],
    );
    report.pulled++;
  }

  Object? _toLocal(SyncEntity e, String key, Object? value) {
    if (value is bool) return value ? 1 : 0;
    if (e.arrayColumns.contains(key) && value is List) return jsonEncode(value);
    return value;
  }

  // ------------------------------------------------------------- helpers

  Future<Set<String>> _columns(String table) async {
    final cached = _columnCache[table];
    if (cached != null) return cached;
    final rows = await _db.customSelect('PRAGMA table_info($table)').get();
    return _columnCache[table] = {for (final r in rows) r.read<String>('name')};
  }

  Future<String?> _cursor(String entity) async {
    final row = await _db.customSelect(
      'SELECT last_pulled_at FROM sync_state WHERE entity = ?',
      variables: [Variable.withString(entity)],
    ).getSingleOrNull();
    return row?.readNullable<String>('last_pulled_at');
  }

  Future<void> _saveCursor(String entity, String value) => _db.customStatement(
        'INSERT INTO sync_state (entity, last_pulled_at) VALUES (?, ?) '
        'ON CONFLICT(entity) DO UPDATE SET last_pulled_at = excluded.last_pulled_at',
        [entity, value],
      );

  Variable _v(Object? value) => switch (value) {
        String s => Variable.withString(s),
        int i => Variable.withInt(i),
        double d => Variable.withReal(d),
        bool b => Variable.withBool(b),
        _ => throw ArgumentError('Unsupported key value: $value'),
      };
}
