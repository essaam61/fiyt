import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/calc/calc.dart';
import '../../../core/theme/app_theme.dart';

class OnboardingData {
  const OnboardingData({
    required this.heightCm,
    required this.weightKg,
    required this.birthDate,
    required this.sex,
    required this.activity,
    required this.goal,
    required this.bodyFatPct,
    required this.energy,
    required this.targetKcal,
  });

  final double heightCm;
  final double weightKg;
  final DateTime birthDate;
  final Sex sex;
  final ActivityLevel activity;
  final Goal goal;
  final double? bodyFatPct;
  final EnergyProfile energy;
  final int targetKcal;
}

typedef _Result = ({OnboardingData data, CalorieAssessment check});

class OnboardingAboutYouPage extends StatefulWidget {
  const OnboardingAboutYouPage({super.key, this.onContinue});

  final ValueChanged<OnboardingData>? onContinue;

  @override
  State<OnboardingAboutYouPage> createState() => _OnboardingAboutYouPageState();
}

class _OnboardingAboutYouPageState extends State<OnboardingAboutYouPage> {
  final _height = TextEditingController(text: '178');
  final _weight = TextEditingController(text: '80');
  final _bodyFat = TextEditingController();
  DateTime? _birthDate = DateTime(1998, 6, 1);
  Sex _sex = Sex.male;
  ActivityLevel _activity = ActivityLevel.moderate;
  Goal _goal = Goal.maintain;

  static const _activityLabels = {
    ActivityLevel.sedentary: 'Sedentary (little or no exercise)',
    ActivityLevel.light: 'Light (1–3 days per week)',
    ActivityLevel.moderate: 'Moderate (3–5 days per week)',
    ActivityLevel.active: 'Active (6–7 days per week)',
    ActivityLevel.veryActive: 'Very active (hard training or physical job)',
  };

  @override
  void dispose() {
    _height.dispose();
    _weight.dispose();
    _bodyFat.dispose();
    super.dispose();
  }

  _Result? _compute() {
    final h = double.tryParse(_height.text);
    final w = double.tryParse(_weight.text);
    final birth = _birthDate;
    if (h == null || w == null || h <= 0 || w <= 0 || birth == null) return null;
    if (ageInYears(birth) <= 0) return null;
    double? bf;
    if (_bodyFat.text.isNotEmpty) {
      bf = double.tryParse(_bodyFat.text);
      if (bf == null || bf <= 0 || bf >= 100) return null;
    }
    final energy = computeEnergyProfile(
      heightCm: h,
      weightKg: w,
      birthDate: birth,
      sex: _sex,
      activity: _activity,
      bodyFatPct: bf,
    );
    final target = calorieTarget(tdee: energy.tdeeKcal.toDouble(), goal: _goal);
    final check = assessCalories(
      dailyKcal: [target.toDouble()],
      tdee: energy.tdeeKcal.toDouble(),
      bmr: energy.bmrKcal.toDouble(),
      sex: _sex,
      weightKg: w,
    );
    final data = OnboardingData(
      heightCm: h,
      weightKg: w,
      birthDate: birth,
      sex: _sex,
      activity: _activity,
      goal: _goal,
      bodyFatPct: bf,
      energy: energy,
      targetKcal: target,
    );
    return (data: data, check: check);
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 25),
      firstDate: DateTime(now.year - 100),
      lastDate: now,
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _continue(_Result r) async {
    if (r.check.needsConfirmation) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Continue with this target?'),
          content: const Text(
              'This target is outside the usual guardrails. You can continue, '
              'but a gentler target is easier to sustain.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Change target')),
            FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Continue anyway')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    widget.onContinue?.call(r.data);
  }

  static String _message(GuardrailWarning w) => switch (w.kind) {
        GuardrailKind.belowBmrFraction =>
          'Below 85% of your BMR. This can hurt energy, recovery and muscle.',
        GuardrailKind.belowAbsoluteMinimum =>
          'Below the general minimum of ${w.limit.round()} kcal per day.',
        GuardrailKind.deficitTooLarge =>
          'A ${(w.value * 100).round()}% deficit is steep. Up to '
              '${(w.limit * 100).round()}% is easier to sustain.',
        GuardrailKind.weeklyLossTooFast =>
          'Estimated loss of ${(w.value * 100).toStringAsFixed(1)}% of body '
              'weight per week is fast and may cost muscle.',
      };

  @override
  Widget build(BuildContext context) {
    final r = _compute();
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text('Step 2 of 4',
                      style: text.bodySmall?.copyWith(color: AppColors.muted)),
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(value: 0.5),
                  const SizedBox(height: 16),
                  Text('About you', style: text.headlineSmall),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: _numField('Height (cm)', _height)),
                    const SizedBox(width: 12),
                    Expanded(child: _numField('Weight (kg)', _weight)),
                  ]),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _pickBirthDate,
                    child: Text(_birthDate == null
                        ? 'Birth date'
                        : 'Birth date: ${_birthDate!.toIso8601String().substring(0, 10)}'),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<Sex>(
                    segments: const [
                      ButtonSegment(value: Sex.male, label: Text('Male')),
                      ButtonSegment(value: Sex.female, label: Text('Female')),
                    ],
                    selected: {_sex},
                    onSelectionChanged: (s) => setState(() => _sex = s.first),
                  ),
                  const SizedBox(height: 12),
                  DropdownMenu<ActivityLevel>(
                    expandedInsets: EdgeInsets.zero,
                    label: const Text('Training days per week'),
                    initialSelection: _activity,
                    dropdownMenuEntries: [
                      for (final e in _activityLabels.entries)
                        DropdownMenuEntry(value: e.key, label: e.value),
                    ],
                    onSelected: (v) => setState(() => _activity = v ?? _activity),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<Goal>(
                    segments: const [
                      ButtonSegment(value: Goal.cut, label: Text('Cut')),
                      ButtonSegment(value: Goal.maintain, label: Text('Maintain')),
                      ButtonSegment(value: Goal.bulk, label: Text('Bulk')),
                    ],
                    selected: {_goal},
                    onSelectionChanged: (s) => setState(() => _goal = s.first),
                  ),
                  const SizedBox(height: 12),
                  _numField('Body fat % (optional, improves accuracy)', _bodyFat),
                  const SizedBox(height: 16),
                  if (r != null) _ResultCard(result: r, message: _message),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Row(children: [
                OutlinedButton(
                    onPressed: () => Navigator.maybePop(context),
                    child: const Text('Back')),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: r == null ? null : () => _continue(r),
                    child: const Text('Continue'),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _numField(String label, TextEditingController c) => TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {}),
      );
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result, required this.message});

  final _Result result;
  final String Function(GuardrailWarning) message;

  @override
  Widget build(BuildContext context) {
    final e = result.data.energy;
    final text = Theme.of(context).textTheme;
    Widget metric(String value, String label) => Expanded(
          child: Column(children: [
            Text(value, style: text.titleLarge),
            Text(label, style: text.bodySmall?.copyWith(color: AppColors.muted)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Calculated from your data',
              style: text.bodySmall?.copyWith(color: AppColors.muted)),
          const SizedBox(height: 10),
          Row(children: [
            metric(e.bmi.toStringAsFixed(1), 'BMI'),
            metric('${e.bmrKcal}', 'BMR kcal'),
            metric('${e.tdeeKcal}', 'TDEE kcal'),
          ]),
          const Divider(height: 24),
          Text('Daily target: ${result.data.targetKcal} kcal',
              style: text.titleMedium),
          for (final w in result.check.warnings)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(message(w),
                  style: text.bodySmall?.copyWith(
                      color: w.severity == GuardrailSeverity.warning
                          ? AppColors.warning
                          : AppColors.muted)),
            ),
        ],
      ),
    );
  }
}
