import 'enums.dart';

/// Whole years between [birthDate] and [on] (defaults to now).
int ageInYears(DateTime birthDate, {DateTime? on}) {
  final today = on ?? DateTime.now();
  var age = today.year - birthDate.year;
  final hadBirthday = today.month > birthDate.month ||
      (today.month == birthDate.month && today.day >= birthDate.day);
  if (!hadBirthday) age--;
  return age;
}

/// Mifflin-St Jeor BMR in kcal/day (unrounded).
double mifflinStJeor({
  required double weightKg,
  required double heightCm,
  required int ageYears,
  required Sex sex,
}) {
  if (weightKg <= 0 || heightCm <= 0 || ageYears <= 0) {
    throw ArgumentError('Weight, height and age must be positive.');
  }
  final base = 10 * weightKg + 6.25 * heightCm - 5 * ageYears;
  return sex == Sex.male ? base + 5 : base - 161;
}

/// Katch-McArdle BMR in kcal/day (unrounded). Needs body fat percentage.
double katchMcArdle({required double weightKg, required double bodyFatPct}) {
  if (weightKg <= 0) throw ArgumentError('Weight must be positive.');
  if (bodyFatPct <= 0 || bodyFatPct >= 100) {
    throw ArgumentError('Body fat percentage must be between 0 and 100.');
  }
  final leanMassKg = weightKg * (1 - bodyFatPct / 100);
  return 370 + 21.6 * leanMassKg;
}

/// Uses Katch-McArdle when body fat is known, otherwise Mifflin-St Jeor.
double calculateBmr({
  required double weightKg,
  required double heightCm,
  required int ageYears,
  required Sex sex,
  double? bodyFatPct,
}) {
  if (bodyFatPct != null) {
    return katchMcArdle(weightKg: weightKg, bodyFatPct: bodyFatPct);
  }
  return mifflinStJeor(
    weightKg: weightKg,
    heightCm: heightCm,
    ageYears: ageYears,
    sex: sex,
  );
}
