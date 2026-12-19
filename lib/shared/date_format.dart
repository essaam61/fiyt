const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];

/// Today / Yesterday / Tomorrow, otherwise "Mon, 14 Dec".
String dayLabel(DateTime day, {DateTime? today}) {
  final now = today ?? DateTime.now();
  final diff = DateTime.utc(day.year, day.month, day.day)
      .difference(DateTime.utc(now.year, now.month, now.day))
      .inDays;
  if (diff == 0) return 'Today';
  if (diff == -1) return 'Yesterday';
  if (diff == 1) return 'Tomorrow';
  return '${_weekdays[day.weekday - 1]}, ${day.day} ${_months[day.month - 1]}';
}
