import 'package:drift/native.dart';
import 'package:fitness_app/core/db/database.dart';
import 'package:fitness_app/features/food/data/food_diary_repository.dart';
import 'package:fitness_app/features/food/data/water_repository.dart';
import 'package:fitness_app/features/home/data/home_repository.dart';
import 'package:fitness_app/features/progress/data/weight_repository.dart';
import 'package:fitness_app/features/settings/data/profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late int changes;
  late FoodDiaryRepository food;
  final day1 = DateTime(2026, 11, 29); // a Sunday
  final day2 = DateTime(2026, 11, 30);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    changes = 0;
    food = FoodDiaryRepository(db, 'u1', onChanged: () => changes++);
  });

  tearDown(() => db.close());

  test('quick add stores a dirty row without a food and notifies sync', () async {
    await food.addQuick(day: day1, slotNo: 3, calories: 350, proteinG: 25);
    final row = await db.select(db.foodEntries).getSingle();
    expect(row.dirty, isTrue);
    expect(row.source, 'quick_add');
    expect(row.foodId, isNull);
    expect(row.loggedOn, '2026-11-29');
    expect(changes, 1);
  });

  test('meal slot must be between 1 and 8', () {
    expect(food.addQuick(day: day1, slotNo: 9, calories: 100), throwsArgumentError);
    expect(food.addQuick(day: day1, slotNo: 0, calories: 100), throwsArgumentError);
  });

  test('copyMeal copies one meal as new dirty rows', () async {
    await food.addQuick(day: day1, slotNo: 2, calories: 300);
    await food.addQuick(day: day1, slotNo: 2, calories: 100);
    await food.addQuick(day: day1, slotNo: 1, calories: 50);
    final n = await food.copyMeal(fromDay: day1, fromSlot: 2, toDay: day2, toSlot: 3);
    expect(n, 2);
    final copied = await (db.select(db.foodEntries)
          ..where((e) => e.loggedOn.equals('2026-11-30')))
        .get();
    expect(copied.map((e) => e.slotNo), [3, 3]);
    expect(copied.every((e) => e.dirty), isTrue);
    final all = await db.select(db.foodEntries).get();
    expect(all.map((e) => e.id).toSet().length, all.length);
  });

  test('copyDay keeps the meal slots', () async {
    await food.addQuick(day: day1, slotNo: 1, calories: 400);
    await food.addQuick(day: day1, slotNo: 4, calories: 600);
    expect(await food.copyDay(fromDay: day1, toDay: day2), 2);
    final copied = await food.watchDay(day2).first;
    expect(copied.map((e) => e.slotNo), [1, 4]);
  });

  test('remove soft-deletes, marks dirty and hides the row', () async {
    await food.addQuick(day: day1, slotNo: 1, calories: 400);
    final id = (await db.select(db.foodEntries).getSingle()).id;
    await food.remove(id);
    final row = await db.select(db.foodEntries).getSingle();
    expect(row.deletedAt, isNotNull);
    expect(row.dirty, isTrue);
    expect(await food.watchDay(day1).first, isEmpty);
  });

  test('logging weight twice in one day updates the same row', () async {
    final weight = WeightRepository(db, 'u1');
    await weight.log(80, day: day1);
    await weight.log(79.5, day: day1);
    final rows = await db.select(db.weightLogs).get();
    expect(rows, hasLength(1));
    expect(rows.single.weightKg, 79.5);
  });

  test('home summary reads goals, totals, weight and the rest day', () async {
    await ProfileRepository(db, 'u1').saveTargets(
        calories: 2200, steps: 10000, waterMl: 3000, from: day1);
    await food.addQuick(day: day1, slotNo: 1, calories: 400);
    await food.addQuick(day: day1, slotNo: 2, calories: 350);
    final water = WaterRepository(db, 'u1');
    await water.add(250, day: day1);
    await water.add(500, day: day1);
    await WeightRepository(db, 'u1').log(80, day: day1);
    await db.customStatement(
        "INSERT INTO user_plans (id, user_id, start_date, is_active) VALUES ('up1', 'u1', '2026-11-01', 1)");
    await db.customStatement(
        "INSERT INTO plan_days (id, user_id, plan_id, weekday, label, is_rest) VALUES ('pd1', 'u1', 'up1', 7, 'Rest', 1)");

    final s = await HomeRepository(db).watchSummary('u1', day1).first;
    expect(s.caloriesEaten, 750);
    expect(s.caloriesGoal, 2200);
    expect(s.caloriesLeft, 1450);
    expect(s.stepsGoal, 10000);
    expect(s.waterMl, 750);
    expect(s.waterGoalMl, 3000);
    expect(s.bodyWeightKg, 80);
    expect(s.hasPlan, isTrue);
    expect(s.isRestDay, isTrue);
    expect(s.latestPr, isNull);
  });

  test('home summary is empty-safe for a new user', () async {
    final s = await HomeRepository(db).watchSummary('new', day1).first;
    expect(s.caloriesEaten, 0);
    expect(s.caloriesGoal, isNull);
    expect(s.hasPlan, isFalse);
    expect(s.bodyWeightKg, isNull);
  });
}
