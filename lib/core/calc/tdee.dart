import 'enums.dart';

/// Total daily energy expenditure (unrounded).
double calculateTdee({required double bmr, required ActivityLevel activity}) {
  if (bmr <= 0) throw ArgumentError('BMR must be positive.');
  return bmr * activity.factor;
}

/// Default calorie adjustment per goal; the user can override it.
const Map<Goal, double> defaultGoalAdjustment = {
  Goal.cut: -0.20,
  Goal.maintain: 0.0,
  Goal.bulk: 0.10,
};

/// Daily calorie target. No clamping here: safety is handled by
/// `assessCalories` in guardrails.dart as warnings, never as a hard block.
int calorieTarget({
  required double tdee,
  required Goal goal,
  double? adjustmentPct,
}) {
  final pct = adjustmentPct ?? defaultGoalAdjustment[goal]!;
  return (tdee * (1 + pct)).round();
}
