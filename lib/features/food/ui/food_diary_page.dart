import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/database.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/date_format.dart';
import '../../../shared/widgets/app_card.dart';
import '../domain/food_providers.dart';
import '../domain/meal_slot.dart';

void _snack(BuildContext context, String message) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

DateTime _previousDay(DateTime d) => DateTime(d.year, d.month, d.day - 1);

class FoodDiaryPage extends ConsumerWidget {
  const FoodDiaryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(selectedDayProvider);
    final entries = ref.watch(dayEntriesProvider).maybeWhen(
          data: (d) => d,
          orElse: () => const <FoodEntry>[],
        );
    final slots = ref.watch(mealSlotsProvider).maybeWhen(
          data: (d) => d,
          orElse: () => MealSlotInfo.defaults,
        );
    final goal = ref.watch(calorieGoalProvider).maybeWhen(data: (d) => d, orElse: () => null);
    final waterMl = ref.watch(waterTotalProvider).maybeWhen(data: (d) => d, orElse: () => 0);

    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.muted);
    final kcal = entries.fold<double>(0, (a, e) => a + e.calories);
    double total(double? Function(FoodEntry) f) =>
        entries.fold<double>(0, (a, e) => a + (f(e) ?? 0));

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(children: [
              IconButton(
                tooltip: 'Previous day',
                onPressed: () => ref.read(selectedDayProvider.notifier).shift(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Center(child: Text(dayLabel(day), style: text.titleLarge)),
              ),
              IconButton(
                tooltip: 'Next day',
                onPressed: () => ref.read(selectedDayProvider.notifier).shift(1),
                icon: const Icon(Icons.chevron_right),
              ),
              PopupMenuButton<String>(
                tooltip: 'More',
                onSelected: (_) async {
                  final n = await ref
                      .read(foodDiaryRepositoryProvider)
                      .copyDay(fromDay: _previousDay(day), toDay: day);
                  if (context.mounted) {
                    _snack(context, n == 0 ? 'Nothing to copy from yesterday' : 'Copied $n items');
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'copy', child: Text("Copy yesterday's meals")),
                ],
              ),
            ]),
            const SizedBox(height: 8),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Calories', style: text.titleSmall),
                  Text(
                      goal == null
                          ? 'Set a daily target'
                          : '${(goal - kcal).round()} kcal left',
                      style: muted),
                ]),
                const SizedBox(height: 6),
                Text(
                    goal == null
                        ? '${kcal.round()} kcal'
                        : '${kcal.round()} / $goal',
                    style: text.headlineSmall),
                if (goal != null && goal > 0) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: (kcal / goal).clamp(0, 1).toDouble(),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                    color: AppColors.accent,
                    backgroundColor: AppColors.border,
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                    'Protein ${total((e) => e.proteinG).round()} g · '
                    'Carbs ${total((e) => e.carbsG).round()} g · '
                    'Fat ${total((e) => e.fatG).round()} g',
                    style: muted),
                const Divider(height: 24),
                Row(children: [
                  Expanded(
                    child: Text('Water  ${(waterMl / 1000).toStringAsFixed(1)} L'),
                  ),
                  OutlinedButton(
                    onPressed: () =>
                        ref.read(waterRepositoryProvider).add(250, day: day),
                    child: const Text('+250 ml'),
                  ),
                ]),
              ]),
            ),
            for (final slot in slots) ...[
              const SizedBox(height: 12),
              _MealCard(
                slot: slot,
                items: [for (final e in entries) if (e.slotNo == slot.slotNo) e],
                day: day,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MealCard extends ConsumerWidget {
  const _MealCard({required this.slot, required this.items, required this.day});

  final MealSlotInfo slot;
  final List<FoodEntry> items;
  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.muted);
    final kcal = items.fold<double>(0, (a, e) => a + e.calories);

    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(slot.name, style: text.titleSmall)),
          Text('${kcal.round()} kcal', style: muted),
          PopupMenuButton<String>(
            tooltip: 'Meal options',
            onSelected: (_) async {
              final n = await ref.read(foodDiaryRepositoryProvider).copyMeal(
                    fromDay: _previousDay(day),
                    fromSlot: slot.slotNo,
                    toDay: day,
                    toSlot: slot.slotNo,
                  );
              if (context.mounted) {
                _snack(context, n == 0 ? 'Nothing to copy from yesterday' : 'Copied $n items');
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'copy',
                child: Text("Copy yesterday's ${slot.name.toLowerCase()}"),
              ),
            ],
          ),
        ]),
        for (final e in items) _EntryRow(entry: e),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => context.push('/food/add?slot=${slot.slotNo}'),
            icon: const Icon(Icons.add),
            label: const Text('Add food'),
          ),
        ),
      ]),
    );
  }
}

class _EntryRow extends ConsumerWidget {
  const _EntryRow({required this.entry});

  final FoodEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final macros = [
      if (entry.proteinG != null) 'P ${entry.proteinG!.round()}',
      if (entry.carbsG != null) 'C ${entry.carbsG!.round()}',
      if (entry.fatG != null) 'F ${entry.fatG!.round()}',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(entry.label ?? 'Quick add'),
            if (macros.isNotEmpty)
              Text(macros, style: text.bodySmall?.copyWith(color: AppColors.muted)),
          ]),
        ),
        Text('${entry.calories.round()}'),
        IconButton(
          tooltip: 'Remove',
          icon: const Icon(Icons.close, size: 20),
          onPressed: () => ref.read(foodDiaryRepositoryProvider).remove(entry.id),
        ),
      ]),
    );
  }
}
