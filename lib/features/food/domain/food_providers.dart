import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database.dart';
import '../../../core/providers.dart';
import 'meal_slot.dart';

/// The day shown in the food diary (date only).
class SelectedDay extends Notifier<DateTime> {
  @override
  DateTime build() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  void shift(int days) => state = DateTime(state.year, state.month, state.day + days);
}

final selectedDayProvider = NotifierProvider<SelectedDay, DateTime>(SelectedDay.new);

final dayEntriesProvider = StreamProvider.autoDispose<List<FoodEntry>>((ref) =>
    ref.watch(foodDiaryRepositoryProvider).watchDay(ref.watch(selectedDayProvider)));

final mealSlotsProvider = StreamProvider.autoDispose<List<MealSlotInfo>>(
    (ref) => ref.watch(foodDiaryRepositoryProvider).watchMealSlots());

final calorieGoalProvider = StreamProvider.autoDispose<int?>((ref) => ref
    .watch(profileRepositoryProvider)
    .watchCalorieGoal(ref.watch(selectedDayProvider)));

final waterTotalProvider = StreamProvider.autoDispose<int>((ref) =>
    ref.watch(waterRepositoryProvider).watchTotal(ref.watch(selectedDayProvider)));

final foodSearchProvider = FutureProvider.autoDispose.family<List<Food>, String>(
    (ref, query) => ref.watch(foodCatalogRepositoryProvider).search(query));
