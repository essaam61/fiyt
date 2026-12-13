enum Sex { male, female }

enum ActivityLevel {
  sedentary('sedentary', 1.2),
  light('light', 1.375),
  moderate('moderate', 1.55),
  active('active', 1.725),
  veryActive('very_active', 1.9);

  const ActivityLevel(this.dbValue, this.factor);

  /// Value stored in profiles.activity_level.
  final String dbValue;

  /// TDEE multiplier applied to BMR.
  final double factor;

  static ActivityLevel fromDb(String value) =>
      values.firstWhere((e) => e.dbValue == value);
}

enum Goal { cut, maintain, bulk }
