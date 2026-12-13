class HomeSummary {
  const HomeSummary({
    this.workoutLabel,
    this.workoutExercises = 0,
    this.isRestDay = false,
    this.caloriesEaten = 0,
    this.caloriesGoal,
    this.steps = 0,
    this.stepsGoal,
    this.waterMl = 0,
    this.waterGoalMl,
    this.latestPr,
    this.bodyWeightKg,
  });

  /// Today's plan day label (Push, Pull, Rest ...), null when there is no active plan.
  final String? workoutLabel;
  final int workoutExercises;
  final bool isRestDay;
  final int caloriesEaten;
  final int? caloriesGoal;
  final int steps;
  final int? stepsGoal;
  final int waterMl;
  final int? waterGoalMl;
  final String? latestPr;
  final double? bodyWeightKg;

  bool get hasPlan => workoutLabel != null;
  int? get caloriesLeft => caloriesGoal == null ? null : caloriesGoal! - caloriesEaten;

  static const empty = HomeSummary();
}
