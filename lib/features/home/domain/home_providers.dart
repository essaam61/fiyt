import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import 'home_summary.dart';

/// Live summary for today, straight from the local database.
final homeSummaryProvider = StreamProvider<HomeSummary>((ref) {
  final userId = ref.watch(userIdProvider);
  return ref.watch(homeRepositoryProvider).watchSummary(userId, DateTime.now());
});
