import 'package:fitness_app/core/calc/calc.dart';
import 'package:flutter_test/flutter_test.dart';

CalorieAssessment check(List<double> kcal, {Sex sex = Sex.male}) =>
    assessCalories(
      dailyKcal: kcal,
      tdee: 2755.125,
      bmr: 1777.5,
      sex: sex,
      weightKg: 80,
    );

Set<GuardrailKind> kinds(CalorieAssessment a) =>
    a.warnings.map((w) => w.kind).toSet();

void main() {
  test('default 20% cut raises no warnings', () {
    final a = check([2204]);
    expect(a.warnings, isEmpty);
    expect(a.needsConfirmation, isFalse);
  });

  test('maintenance and surplus raise no warnings', () {
    expect(check([2755]).warnings, isEmpty);
    expect(check([3000]).warnings, isEmpty);
    expect(check([3000]).weeklyLossKg, 0);
  });

  test('deficit between 20% and 25% is only a caution', () {
    final a = check([2100]);
    expect(kinds(a), {GuardrailKind.deficitTooLarge});
    expect(a.warnings.single.severity, GuardrailSeverity.caution);
    expect(a.needsConfirmation, isFalse);
  });

  test('deficit above 25% needs confirmation, plus fast weekly loss', () {
    final a = check([1700]);
    expect(kinds(a),
        {GuardrailKind.deficitTooLarge, GuardrailKind.weeklyLossTooFast});
    expect(a.needsConfirmation, isTrue);
  });

  test('below 0.85 x BMR and below the male minimum', () {
    final a = check([1400]);
    expect(kinds(a), containsAll({
      GuardrailKind.belowBmrFraction,
      GuardrailKind.belowAbsoluteMinimum,
    }));
    expect(a.needsConfirmation, isTrue);
  });

  test('female minimum is lower than male minimum', () {
    final female = assessCalories(
        dailyKcal: [1300], tdee: 1700, bmr: 1400, sex: Sex.female, weightKg: 60);
    expect(kinds(female).contains(GuardrailKind.belowAbsoluteMinimum), isFalse);
    final male = assessCalories(
        dailyKcal: [1300], tdee: 1700, bmr: 1400, sex: Sex.male, weightKg: 60);
    expect(kinds(male).contains(GuardrailKind.belowAbsoluteMinimum), isTrue);
  });

  test('judges the weekly average, not single days', () {
    // Five low days and two high days average about 2,429 kcal.
    final a = check([2000, 2000, 2000, 2000, 2000, 3500, 3500]);
    expect(a.averageKcal, closeTo(2428.57, 0.01));
    expect(a.warnings, isEmpty);
  });

  test('custom config tightens the limits', () {
    final a = assessCalories(
      dailyKcal: [2204],
      tdee: 2755.125,
      bmr: 1777.5,
      sex: Sex.male,
      weightKg: 80,
      config: const GuardrailConfig(cautionDeficitPct: 0.10),
    );
    expect(kinds(a), {GuardrailKind.deficitTooLarge});
  });

  test('rejects invalid input', () {
    expect(() => check([]), throwsArgumentError);
    expect(() => check(List<double>.filled(8, 2000)), throwsArgumentError);
  });
}
