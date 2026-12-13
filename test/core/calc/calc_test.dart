import 'package:fitness_app/core/calc/calc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BMI', () {
    test('80 kg at 178 cm', () {
      expect(calculateBmi(heightCm: 178, weightKg: 80), 25.2);
    });

    test('category boundaries', () {
      expect(bmiCategory(18.4), BmiCategory.underweight);
      expect(bmiCategory(18.5), BmiCategory.normal);
      expect(bmiCategory(24.9), BmiCategory.normal);
      expect(bmiCategory(25.0), BmiCategory.overweight);
      expect(bmiCategory(30.0), BmiCategory.obese);
    });

    test('rejects non-positive input', () {
      expect(() => calculateBmi(heightCm: 0, weightKg: 80), throwsArgumentError);
      expect(() => calculateBmi(heightCm: 178, weightKg: -1), throwsArgumentError);
    });
  });

  group('Age', () {
    test('birthday not reached yet', () {
      expect(ageInYears(DateTime(1998, 12, 1), on: DateTime(2026, 11, 27)), 27);
    });

    test('birthday today', () {
      expect(ageInYears(DateTime(1998, 11, 27), on: DateTime(2026, 11, 27)), 28);
    });
  });

  group('BMR', () {
    test('Mifflin-St Jeor male', () {
      final v = mifflinStJeor(
          weightKg: 80, heightCm: 178, ageYears: 28, sex: Sex.male);
      expect(v, closeTo(1777.5, 0.001));
    });

    test('Mifflin-St Jeor female', () {
      final v = mifflinStJeor(
          weightKg: 80, heightCm: 178, ageYears: 28, sex: Sex.female);
      expect(v, closeTo(1611.5, 0.001));
    });

    test('Katch-McArdle at 15% body fat', () {
      expect(katchMcArdle(weightKg: 80, bodyFatPct: 15), closeTo(1838.8, 0.001));
    });

    test('body fat switches the formula', () {
      final v = calculateBmr(
          weightKg: 80, heightCm: 178, ageYears: 28, sex: Sex.male, bodyFatPct: 15);
      expect(v, closeTo(1838.8, 0.001));
    });

    test('rejects invalid body fat', () {
      expect(() => katchMcArdle(weightKg: 80, bodyFatPct: 0), throwsArgumentError);
      expect(() => katchMcArdle(weightKg: 80, bodyFatPct: 100), throwsArgumentError);
    });
  });

  group('TDEE and targets', () {
    test('moderate activity multiplier', () {
      expect(calculateTdee(bmr: 1777.5, activity: ActivityLevel.moderate),
          closeTo(2755.125, 0.001));
    });

    test('goal adjustments', () {
      expect(calorieTarget(tdee: 2755.125, goal: Goal.maintain), 2755);
      expect(calorieTarget(tdee: 2755.125, goal: Goal.cut), 2204);
      expect(calorieTarget(tdee: 2755.125, goal: Goal.bulk), 3031);
    });

    test('custom adjustment overrides the default', () {
      expect(
          calorieTarget(
              tdee: 2500, goal: Goal.cut, adjustmentPct: -0.10),
          2250);
    });

    test('activity level maps to and from the database value', () {
      expect(ActivityLevel.fromDb('very_active'), ActivityLevel.veryActive);
      expect(ActivityLevel.veryActive.dbValue, 'very_active');
    });
  });

  group('computeEnergyProfile', () {
    test('matches the onboarding example', () {
      final p = computeEnergyProfile(
        heightCm: 178,
        weightKg: 80,
        birthDate: DateTime(1998, 6, 1),
        sex: Sex.male,
        activity: ActivityLevel.moderate,
        on: DateTime(2026, 11, 27),
      );
      expect(p.bmi, 25.2);
      expect(p.bmrKcal, 1778);
      expect(p.tdeeKcal, 2755);
    });
  });
}
