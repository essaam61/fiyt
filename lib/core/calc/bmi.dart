enum BmiCategory { underweight, normal, overweight, obese }

/// BMI rounded to 1 decimal, matching the generated `profiles.bmi` column.
double calculateBmi({required double heightCm, required double weightKg}) {
  if (heightCm <= 0 || weightKg <= 0) {
    throw ArgumentError('Height and weight must be positive.');
  }
  final meters = heightCm / 100;
  final raw = weightKg / (meters * meters);
  return (raw * 10).round() / 10;
}

/// WHO adult categories.
BmiCategory bmiCategory(double bmi) {
  if (bmi < 18.5) return BmiCategory.underweight;
  if (bmi < 25) return BmiCategory.normal;
  if (bmi < 30) return BmiCategory.overweight;
  return BmiCategory.obese;
}
