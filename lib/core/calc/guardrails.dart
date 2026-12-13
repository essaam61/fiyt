import 'enums.dart';

enum GuardrailKind {
  belowBmrFraction,
  belowAbsoluteMinimum,
  deficitTooLarge,
  weeklyLossTooFast,
}

/// caution = shown as a note; warning = needs explicit user confirmation.
enum GuardrailSeverity { caution, warning }

/// Tunable limits. Defaults are conservative starting guardrails, not medical advice.
class GuardrailConfig {
  const GuardrailConfig({
    this.bmrFraction = 0.85,
    this.minKcalFemale = 1200,
    this.minKcalMale = 1500,
    this.cautionDeficitPct = 0.20,
    this.maxDeficitPct = 0.25,
    this.maxWeeklyLossPct = 0.01,
    this.kcalPerKg = 7700,
  });

  final double bmrFraction;
  final double minKcalFemale;
  final double minKcalMale;
  final double cautionDeficitPct;
  final double maxDeficitPct;
  final double maxWeeklyLossPct; // of body weight per week
  final double kcalPerKg; // rough energy equivalent of 1 kg body weight

  static const defaults = GuardrailConfig();
}

class GuardrailWarning {
  const GuardrailWarning(this.kind, this.severity,
      {required this.value, required this.limit});

  final GuardrailKind kind;
  final GuardrailSeverity severity;

  /// The user's number and the limit it crossed, for the message text.
  final double value;
  final double limit;
}

class CalorieAssessment {
  const CalorieAssessment({
    required this.averageKcal,
    required this.deficitKcal,
    required this.deficitPct,
    required this.weeklyLossKg,
    required this.weeklyLossPctBody,
    required this.warnings,
  });

  final double averageKcal;
  final double deficitKcal; // negative = surplus
  final double deficitPct;
  final double weeklyLossKg;
  final double weeklyLossPctBody;
  final List<GuardrailWarning> warnings;

  /// The UI asks "Are you sure?" when true. The user may still continue.
  bool get needsConfirmation =>
      warnings.any((w) => w.severity == GuardrailSeverity.warning);
}

/// Checks the weekly AVERAGE of [dailyKcal] (1 to 7 days), so calorie cycling
/// is judged over the week instead of locking every single day.
CalorieAssessment assessCalories({
  required List<double> dailyKcal,
  required double tdee,
  required double bmr,
  required Sex sex,
  required double weightKg,
  GuardrailConfig config = GuardrailConfig.defaults,
}) {
  if (dailyKcal.isEmpty || dailyKcal.length > 7) {
    throw ArgumentError('Provide between 1 and 7 daily calorie values.');
  }
  if (dailyKcal.any((k) => k < 0) || tdee <= 0 || bmr <= 0 || weightKg <= 0) {
    throw ArgumentError('Calories, TDEE, BMR and weight must be positive.');
  }

  final avg = dailyKcal.reduce((a, b) => a + b) / dailyKcal.length;
  final warnings = <GuardrailWarning>[];

  final bmrFloor = bmr * config.bmrFraction;
  if (avg < bmrFloor) {
    warnings.add(GuardrailWarning(
        GuardrailKind.belowBmrFraction, GuardrailSeverity.warning,
        value: avg, limit: bmrFloor));
  }

  final absoluteMin =
      sex == Sex.male ? config.minKcalMale : config.minKcalFemale;
  if (avg < absoluteMin) {
    warnings.add(GuardrailWarning(
        GuardrailKind.belowAbsoluteMinimum, GuardrailSeverity.warning,
        value: avg, limit: absoluteMin));
  }

  final deficit = tdee - avg;
  final deficitPct = deficit > 0 ? deficit / tdee : 0.0;
  final weeklyLossKg = deficit > 0 ? deficit * 7 / config.kcalPerKg : 0.0;
  final weeklyLossPct = weeklyLossKg / weightKg;

  // Compare at whole-percent precision so a default 20% cut (which becomes
  // 20.004% after rounding calories) is not flagged.
  final pctRounded = (deficitPct * 100).round() / 100;
  if (pctRounded > config.maxDeficitPct) {
    warnings.add(GuardrailWarning(
        GuardrailKind.deficitTooLarge, GuardrailSeverity.warning,
        value: deficitPct, limit: config.maxDeficitPct));
  } else if (pctRounded > config.cautionDeficitPct) {
    warnings.add(GuardrailWarning(
        GuardrailKind.deficitTooLarge, GuardrailSeverity.caution,
        value: deficitPct, limit: config.cautionDeficitPct));
  }

  if (weeklyLossPct > config.maxWeeklyLossPct) {
    warnings.add(GuardrailWarning(
        GuardrailKind.weeklyLossTooFast, GuardrailSeverity.warning,
        value: weeklyLossPct, limit: config.maxWeeklyLossPct));
  }

  return CalorieAssessment(
    averageKcal: avg,
    deficitKcal: deficit,
    deficitPct: deficitPct,
    weeklyLossKg: weeklyLossKg,
    weeklyLossPctBody: weeklyLossPct,
    warnings: warnings,
  );
}
