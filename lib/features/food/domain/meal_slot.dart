class MealSlotInfo {
  const MealSlotInfo(this.slotNo, this.name);

  final int slotNo; // 1..8
  final String name;

  /// Used until the user customizes meals (stored in meal_slots).
  static const defaults = [
    MealSlotInfo(1, 'Breakfast'),
    MealSlotInfo(2, 'Lunch'),
    MealSlotInfo(3, 'Dinner'),
    MealSlotInfo(4, 'Snack'),
  ];
}
