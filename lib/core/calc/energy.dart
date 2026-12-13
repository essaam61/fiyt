import 'bmi.dart';
import 'bmr.dart';
import 'enums.dart';
import 'tdee.dart';

/// Values stored in profiles.bmi / bmr_kcal / tdee_kcal.
class EnergyProfile {
  const EnergyProfile({
    required this.bmi,
    required this.bmrKcal,
    required this.tdeeKcal,
  });

  final double bmi;
  final int bmrKcal;
  final int tdeeKcal;
}

/// Recompute whenever height, weight, age, activity or body fat changes.
/// TDEE is derived from the unrounded BMR, then both are rounded.
EnergyProfile computeEnergyProfile({
  required double heightCm,
  required double weightKg,
  required DateTime birthDate,
  required Sex sex,
  required ActivityLevel activity,
  double? bodyFatPct,
  DateTime? on,
}) {
  final bmr = calculateBmr(
    weightKg: weightKg,
    heightCm: heightCm,
    ageYears: ageInYears(birthDate, on: on),
    sex: sex,
    bodyFatPct: bodyFatPct,
  );
  final tdee = calculateTdee(bmr: bmr, activity: activity);
  return EnergyProfile(
    bmi: calculateBmi(heightCm: heightCm, weightKg: weightKg),
    bmrKcal: bmr.round(),
    tdeeKcal: tdee.round(),
  );
}
