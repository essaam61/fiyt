import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/number_field.dart';
import '../domain/food_providers.dart';
import '../domain/meal_slot.dart';

/// Direct calories and optional macros: no food name, no brand.
class QuickAddPage extends ConsumerStatefulWidget {
  const QuickAddPage({super.key, required this.slotNo});

  final int slotNo;

  @override
  ConsumerState<QuickAddPage> createState() => _QuickAddPageState();
}

class _QuickAddPageState extends ConsumerState<QuickAddPage> {
  final _kcal = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  late int _slot = widget.slotNo;

  @override
  void dispose() {
    _kcal.dispose();
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final kcal = parseNumber(_kcal);
    if (kcal == null) return;
    await ref.read(foodDiaryRepositoryProvider).addQuick(
          day: ref.read(selectedDayProvider),
          slotNo: _slot,
          calories: kcal,
          proteinG: parseNumber(_protein),
          carbsG: parseNumber(_carbs),
          fatG: parseNumber(_fat),
        );
    if (mounted) context.go('/food');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final slots = ref
        .watch(mealSlotsProvider)
        .maybeWhen(data: (d) => d, orElse: () => MealSlotInfo.defaults);
    final slot = slots.any((s) => s.slotNo == _slot) ? _slot : slots.first.slotNo;
    final slotName = slots.firstWhere((s) => s.slotNo == slot).name;
    final kcal = parseNumber(_kcal);

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(20), children: [
              Row(children: [
                Expanded(child: Text('Quick Add', style: text.headlineSmall)),
                OutlinedButton(onPressed: () => context.pop(), child: const Text('Close')),
              ]),
              const SizedBox(height: 16),
              DropdownMenu<int>(
                expandedInsets: EdgeInsets.zero,
                label: const Text('Meal'),
                initialSelection: slot,
                dropdownMenuEntries: [
                  for (final s in slots) DropdownMenuEntry(value: s.slotNo, label: s.name),
                ],
                onSelected: (v) => setState(() => _slot = v ?? _slot),
              ),
              const SizedBox(height: 16),
              NumberField(
                label: 'Calories (kcal)',
                controller: _kcal,
                large: true,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: NumberField(label: 'Protein (g)', controller: _protein)),
                const SizedBox(width: 12),
                Expanded(child: NumberField(label: 'Carbs (g)', controller: _carbs)),
                const SizedBox(width: 12),
                Expanded(child: NumberField(label: 'Fat (g)', controller: _fat)),
              ]),
              const SizedBox(height: 12),
              Text('No name or brand needed. Macros are optional.',
                  style: text.bodySmall?.copyWith(color: AppColors.muted)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: kcal == null ? null : _save,
                child: Text(
                    kcal == null ? 'Add to $slotName' : 'Add ${kcal.round()} kcal to $slotName'),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
