import 'package:drift/native.dart';
import 'package:fitness_app/core/db/database.dart';
import 'package:fitness_app/features/food/data/food_catalog_repository.dart';
import 'package:fitness_app/features/food/data/food_diary_repository.dart';
import 'package:fitness_app/features/food/data/water_repository.dart';
import 'package:fitness_app/features/settings/data/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';

const ts = '2026-11-29T10:00:00.000Z';

void main() {
  late AppDatabase db;
  late FoodCatalogRepository catalog;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    catalog = FoodCatalogRepository(db, 'u1');
  });

  tearDown(() => db.close());

  Future<void> insertFood(String id, String name,
          {String? brand, String? owner, bool deleted = false}) =>
      db.customStatement(
        'INSERT INTO foods (id, name, brand, serving_g, calories, owner_id, deleted_at, created_at, updated_at, dirty) '
        'VALUES (?, ?, ?, 100, 100, ?, ?, ?, ?, 0)',
        [id, name, brand, owner, deleted ? ts : null, ts, ts],
      );

  group('food search', () {
    test('matches name or brand, ignoring case', () async {
      await insertFood('1', 'Rolled Oats');
      await insertFood('2', 'Old Fashioned Oats', brand: 'Quaker');
      await insertFood('3', 'Banana');
      expect((await catalog.search('oats')).map((f) => f.name),
          ['Old Fashioned Oats', 'Rolled Oats']);
      expect((await catalog.search('QUAKER')).map((f) => f.name), ['Old Fashioned Oats']);
      expect(await catalog.search('banana'), hasLength(1));
    });

    test('empty query lists foods A to Z', () async {
      await insertFood('1', 'Rice');
      await insertFood('2', 'Apple');
      expect((await catalog.search('')).map((f) => f.name), ['Apple', 'Rice']);
    });

    test('hides deleted foods and other users custom foods', () async {
      await insertFood('1', 'Global');
      await insertFood('2', 'Mine', owner: 'u1');
      await insertFood('3', 'Secret', owner: 'other');
      await insertFood('4', 'Gone', deleted: true);
      expect((await catalog.search('')).map((f) => f.name), ['Global', 'Mine']);
    });

    test('create stores a dirty custom food that search finds; no brand = Generic', () async {
      final f = await catalog.create(
          name: ' Protein bar ', brand: '  ', calories: 210, proteinG: 20);
      expect(f.name, 'Protein bar');
      expect(f.brand, isNull);
      expect(f.ownerId, 'u1');
      expect(f.dirty, isTrue);
      expect((await catalog.search('protein')).single.id, f.id);
    });

    test('create validates input', () {
      expect(catalog.create(name: ' ', calories: 100), throwsArgumentError);
      expect(catalog.create(name: 'X', calories: -1), throwsArgumentError);
      expect(catalog.create(name: 'X', calories: 1, servingG: 0), throwsArgumentError);
    });
  });

  group('diary support', () {
    test('default meal slots until customized', () async {
      final food = FoodDiaryRepository(db, 'u1');
      final slots = await food.watchMealSlots().first;
      expect(slots.map((s) => s.name), ['Breakfast', 'Lunch', 'Dinner', 'Snack']);

      await db.customStatement(
          'INSERT INTO meal_slots (user_id, slot_no, name, created_at, updated_at, dirty) VALUES (?, ?, ?, ?, ?, 0)',
          ['u1', 1, 'Pre-workout', ts, ts]);
      await db.customStatement(
          'INSERT INTO meal_slots (user_id, slot_no, name, created_at, updated_at, dirty) VALUES (?, ?, ?, ?, ?, 0)',
          ['u1', 2, 'Post-workout', ts, ts]);
      final custom = await food.watchMealSlots().first;
      expect(custom.map((s) => s.name), ['Pre-workout', 'Post-workout']);
    });

    test('water total for the day', () async {
      final water = WaterRepository(db, 'u1');
      final day = DateTime(2026, 11, 29);
      await water.add(250, day: day);
      await water.add(500, day: day);
      await water.add(300, day: DateTime(2026, 11, 30));
      expect(await water.watchTotal(day).first, 750);
      expect(await water.watchTotal(DateTime(2026, 11, 28)).first, 0);
    });

    test('calorie goal uses the newest target effective on that day', () async {
      final profile = ProfileRepository(db, 'u1');
      await profile.saveTargets(calories: 2200, from: DateTime(2026, 11, 29));
      await profile.saveTargets(calories: 2000, from: DateTime(2026, 11, 30));
      expect(await profile.watchCalorieGoal(DateTime(2026, 11, 28)).first, isNull);
      expect(await profile.watchCalorieGoal(DateTime(2026, 11, 29)).first, 2200);
      expect(await profile.watchCalorieGoal(DateTime(2026, 12, 1)).first, 2000);
    });
  });
}
