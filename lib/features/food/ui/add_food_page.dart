import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/database.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/food_providers.dart';
import '../domain/meal_slot.dart';

/// Search-first: look up a food by name or brand (natural foods show as Generic).
class AddFoodPage extends ConsumerStatefulWidget {
  const AddFoodPage({super.key, required this.slotNo});

  final int slotNo;

  @override
  ConsumerState<AddFoodPage> createState() => _AddFoodPageState();
}

class _AddFoodPageState extends ConsumerState<AddFoodPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _soon(String feature) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature needs the phone app (coming soon).')));

  Future<void> _create() async {
    await context.push('/food/create?name=${Uri.encodeQueryComponent(_query)}');
    ref.invalidate(foodSearchProvider);
  }

  Future<void> _add(Food food) async {
    final qty = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _QuantitySheet(food: food),
    );
    if (qty == null || !mounted) return;
    await ref.read(foodDiaryRepositoryProvider).addFood(
          day: ref.read(selectedDayProvider),
          slotNo: widget.slotNo,
          foodId: food.id,
          label: food.brand == null ? food.name : '${food.name} · ${food.brand}',
          quantity: qty,
          calories: food.calories * qty,
          proteinG: food.proteinG * qty,
          carbsG: food.carbsG * qty,
          fatG: food.fatG * qty,
          source: 'search',
        );
    if (mounted) context.go('/food');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.muted);
    final slots = ref
        .watch(mealSlotsProvider)
        .maybeWhen(data: (d) => d, orElse: () => MealSlotInfo.defaults);
    final slotName = slots
            .where((s) => s.slotNo == widget.slotNo)
            .map((s) => s.name)
            .firstOrNull ??
        'Meal ${widget.slotNo}';
    final results = ref.watch(foodSearchProvider(_query));

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(children: [
              Expanded(child: Text('Add to $slotName', style: text.headlineSmall)),
              OutlinedButton(onPressed: () => context.go('/food'), child: const Text('Close')),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(
                labelText: 'Search by food name or brand',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: results.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Search failed: $e')),
              data: (foods) => foods.isEmpty
                  ? Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(_query.isEmpty ? 'No foods yet' : 'No foods match "$_query"'),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                          onPressed: _create,
                          icon: const Icon(Icons.add),
                          label: const Text('Create food'),
                        ),
                      ]),
                    )
                  : ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      children: [
                        for (final f in foods)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(f.name),
                            subtitle: Text(
                                '${f.brand ?? 'Generic'} · ${f.servingG.round()} g · '
                                '${f.calories.round()} kcal',
                                style: muted),
                            trailing: const Icon(Icons.add_circle_outline),
                            onTap: () => _add(f),
                          ),
                        TextButton.icon(
                          onPressed: _create,
                          icon: const Icon(Icons.add),
                          label: const Text('Create food'),
                        ),
                      ],
                    ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Other ways to add', style: muted),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _soon('Barcode Scan'),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Barcode Scan'),
                ),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/food/quick-add?slot=${widget.slotNo}'),
                    icon: const Icon(Icons.bolt),
                    label: const Text('Quick Add'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _soon('Meal Scan'),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Meal Scan · Beta',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _QuantitySheet extends StatefulWidget {
  const _QuantitySheet({required this.food});

  final Food food;

  @override
  State<_QuantitySheet> createState() => _QuantitySheetState();
}

class _QuantitySheetState extends State<_QuantitySheet> {
  final _qty = TextEditingController(text: '1');

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  double get _value => double.tryParse(_qty.text.trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    final f = widget.food;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(f.name, style: text.titleMedium),
        Text('${f.brand ?? 'Generic'} · 1 serving = ${f.servingG.round()} g',
            style: text.bodySmall?.copyWith(color: AppColors.muted)),
        const SizedBox(height: 16),
        TextField(
          controller: _qty,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Servings'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        Text('${(f.calories * _value).round()} kcal', style: text.headlineSmall),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _value > 0 ? () => Navigator.pop(context, _value) : null,
            child: const Text('Add'),
          ),
        ),
      ]),
    );
  }
}
