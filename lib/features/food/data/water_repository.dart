import 'package:drift/drift.dart';

import '../../../core/db/database.dart';
import '../../../core/db/stamp.dart';

class WaterRepository {
  WaterRepository(this._db, this._userId, {this.onChanged});

  final AppDatabase _db;
  final String _userId;
  final void Function()? onChanged;

  Future<void> add(int ml, {DateTime? day}) async {
    if (ml <= 0) throw ArgumentError('Water amount must be positive.');
    await _db.into(_db.waterLogs).insert(WaterLogsCompanion.insert(
          id: newId(),
          userId: _userId,
          loggedOn: isoDay(day ?? DateTime.now()),
          ml: ml,
          updatedAt: Value(nowUtc()),
          dirty: const Value(true),
        ));
    onChanged?.call();
  }

  /// Total ml logged on [day], live.
  Stream<int> watchTotal(DateTime day) => _db
      .customSelect(
        'SELECT COALESCE(SUM(ml), 0) AS total FROM water_logs '
        'WHERE user_id = ?1 AND logged_on = ?2 AND deleted_at IS NULL',
        variables: [Variable.withString(_userId), Variable.withString(isoDay(day))],
        readsFrom: {_db.waterLogs},
      )
      .watchSingle()
      .map((r) => (r.data['total'] as num).round());
}
