import 'package:drift/drift.dart';

import '../../../core/db/database.dart';
import '../../../core/db/stamp.dart';

/// Foods you can search: global ones (owner null) plus your own custom foods.
class FoodCatalogRepository {
  FoodCatalogRepository(this._db, this._userId, {this.onChanged});

  final AppDatabase _db;
  final String _userId;
  final void Function()? onChanged;

  /// Matches food name or brand (case-insensitive for ASCII). Empty query lists foods A-Z.
  Future<List<Food>> search(String query, {int limit = 30}) {
    final q = query.trim();
    final stmt = _db.select(_db.foods)
      ..where((f) {
        final visible =
            f.deletedAt.isNull() & (f.ownerId.isNull() | f.ownerId.equals(_userId));
        if (q.isEmpty) return visible;
        final like = '%$q%';
        return visible & (f.name.like(like) | f.brand.like(like));
      })
      ..orderBy([(f) => OrderingTerm.asc(f.name)])
      ..limit(limit);
    return stmt.get();
  }

  /// Custom food. Nutrition values are per [servingG] grams. No brand = Generic.
  Future<Food> create({
    required String name,
    String? brand,
    double servingG = 100,
    required double calories,
    double proteinG = 0,
    double carbsG = 0,
    double fatG = 0,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) throw ArgumentError('Food name is required.');
    if (calories < 0 || servingG <= 0) {
      throw ArgumentError('Calories and serving size must be valid.');
    }
    final cleanBrand = brand?.trim();
    final id = newId();
    await _db.into(_db.foods).insert(FoodsCompanion.insert(
          id: id,
          name: cleanName,
          brand: Value(cleanBrand == null || cleanBrand.isEmpty ? null : cleanBrand),
          servingG: Value(servingG),
          calories: calories,
          proteinG: Value(proteinG),
          carbsG: Value(carbsG),
          fatG: Value(fatG),
          ownerId: Value(_userId),
          updatedAt: Value(nowUtc()),
          dirty: const Value(true),
        ));
    onChanged?.call();
    return (_db.select(_db.foods)..where((f) => f.id.equals(id))).getSingle();
  }
}
