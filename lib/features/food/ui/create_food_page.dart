import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/number_field.dart';

/// A custom food. Leave the brand empty for natural foods (they show as Generic).
class CreateFoodPage extends ConsumerStatefulWidget {
  const CreateFoodPage({super.key, this.initialName = ''});

  final String initialName;

  @override
  ConsumerState<CreateFoodPage> createState() => _CreateFoodPageState();
}

class _CreateFoodPageState extends ConsumerState<CreateFoodPage> {
  late final _name = TextEditingController(text: widget.initialName);
  final _brand = TextEditingController();
  final _serving = TextEditingController(text: '100');
  final _kcal = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _brand, _serving, _kcal, _protein, _carbs, _fat]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _valid =>
      _name.text.trim().isNotEmpty &&
      parseNumber(_kcal) != null &&
      (parseNumber(_serving) ?? 0) > 0;

  Future<void> _save() async {
    await ref.read(foodCatalogRepositoryProvider).create(
          name: _name.text,
          brand: _brand.text,
          servingG: parseNumber(_serving)!,
          calories: parseNumber(_kcal)!,
          proteinG: parseNumber(_protein) ?? 0,
          carbsG: parseNumber(_carbs) ?? 0,
          fatG: parseNumber(_fat) ?? 0,
        );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    void refresh() => setState(() {});
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.all(20), children: [
              Row(children: [
                Expanded(child: Text('Create food', style: text.headlineSmall)),
                OutlinedButton(onPressed: () => context.pop(), child: const Text('Close')),
              ]),
              const SizedBox(height: 16),
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Food name'),
                onChanged: (_) => refresh(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _brand,
                decoration: const InputDecoration(labelText: 'Brand (optional)'),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: NumberField(
                        label: 'Serving (g)', controller: _serving, onChanged: refresh)),
                const SizedBox(width: 12),
                Expanded(
                    child: NumberField(
                        label: 'Calories (kcal)', controller: _kcal, onChanged: refresh)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: NumberField(label: 'Protein (g)', controller: _protein)),
                const SizedBox(width: 12),
                Expanded(child: NumberField(label: 'Carbs (g)', controller: _carbs)),
                const SizedBox(width: 12),
                Expanded(child: NumberField(label: 'Fat (g)', controller: _fat)),
              ]),
              const SizedBox(height: 12),
              Text('Values are per serving. Empty brand means Generic.',
                  style: text.bodySmall?.copyWith(color: AppColors.muted)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _valid ? _save : null,
                child: const Text('Save food'),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
