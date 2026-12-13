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
}
