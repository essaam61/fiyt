import 'package:drift/drift.dart';

import '../../../core/db/database.dart';
import '../../../core/db/stamp.dart';

class WeightRepository {
  WeightRepository(this._db, this._userId, {this.onChanged});

  final AppDatabase _db;
  final String _userId;
  final void Function()? onChanged;

  /// One weight per day (the server enforces unique user + day), so logging
  /// again the same day updates the existing row, even a soft-deleted one.
  Future<void> log(double kg, {DateTime? day}) async {
    if (kg <= 0) throw ArgumentError('Weight must be positive.');
    final d = isoDay(day ?? DateTime.now());
    final existing = await (_db.select(_db.weightLogs)
          ..where((w) => w.userId.equals(_userId) & w.loggedOn.equals(d)))
        .getSingleOrNull();
    final now = nowUtc();
    if (existing == null) {
      await _db.into(_db.weightLogs).insert(WeightLogsCompanion.insert(
            id: newId(),
            userId: _userId,
            loggedOn: d,
            weightKg: kg,
            updatedAt: Value(now),
            dirty: const Value(true),
          ));
    } else {
      await (_db.update(_db.weightLogs)..where((w) => w.id.equals(existing.id))).write(
        WeightLogsCompanion(
          weightKg: Value(kg),
          updatedAt: Value(now),
          deletedAt: const Value(null),
          dirty: const Value(true),
        ),
      );
    }
    onChanged?.call();
  }
}
