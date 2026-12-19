import 'package:fitness_app/shared/date_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 14); // a Monday

  test('relative labels', () {
    expect(dayLabel(DateTime(2026, 12, 14), today: today), 'Today');
    expect(dayLabel(DateTime(2026, 12, 13), today: today), 'Yesterday');
    expect(dayLabel(DateTime(2026, 12, 15), today: today), 'Tomorrow');
  });

  test('other days show weekday and date', () {
    expect(dayLabel(DateTime(2026, 12, 20), today: today), 'Sun, 20 Dec');
  });
}
