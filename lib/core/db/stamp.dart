import 'package:uuid/uuid.dart';

const _uuid = Uuid();

String newId() => _uuid.v4();

/// All stored timestamps are UTC so they compare correctly with the server.
DateTime nowUtc() => DateTime.now().toUtc();

/// ISO calendar day used by *_on / day columns, e.g. 2026-11-29.
String isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
