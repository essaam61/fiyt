import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/app_card.dart';
import '../domain/home_providers.dart';
import '../domain/home_summary.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  static const _weekdays = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(homeSummaryProvider).maybeWhen(
          data: (d) => d,
          orElse: () => HomeSummary.empty,
        );
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final muted = text.bodySmall?.copyWith(color: AppColors.muted);

    // Progress bar only when a goal exists.
    Widget bar(int value, int? goal) => goal == null || goal <= 0
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(
              value: (value / goal).clamp(0, 1).toDouble(),
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: AppColors.accent,
              backgroundColor: AppColors.border,
            ),
          );

    Widget linkCard(String route, Widget child) => AppCard(
          onTap: () => context.go(route),
          child: Row(children: [
            Expanded(child: child),
            const Icon(Icons.chevron_right, color: AppColors.accentText),
          ]),
        );

    final String workoutTitle;
    final String workoutDetail;
    if (!s.hasPlan) {
      workoutTitle = 'No plan yet';
      workoutDetail = 'Choose a workout split';
    } else if (s.isRestDay) {
      workoutTitle = 'Rest day';
      workoutDetail = 'Recovery';
    } else {
      workoutTitle = s.workoutLabel!;
      workoutDetail =
          s.workoutExercises == 0 ? 'No exercises yet' : '${s.workoutExercises} exercises';
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('${_weekdays[now.weekday - 1]}, ${now.day} ${_months[now.month - 1]}',
                style: muted),
            Text('Today', style: text.headlineSmall),
            const SizedBox(height: 16),
            linkCard(
              '/workout',
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Planned workout', style: muted),
                Text(workoutTitle, style: text.titleMedium),
                Text(workoutDetail, style: muted),
              ]),
            ),
            const SizedBox(height: 12),
            AppCard(
              onTap: () => context.go('/food'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Calories', style: text.titleSmall),
                  Text(
                      s.caloriesLeft == null
                          ? 'Set a daily target'
                          : '${s.caloriesLeft} kcal left',
                      style: muted),
                ]),
                const SizedBox(height: 6),
                Text(
                    s.caloriesGoal == null
                        ? '${s.caloriesEaten} kcal'
                        : '${s.caloriesEaten} / ${s.caloriesGoal}',
                    style: text.headlineSmall),
                bar(s.caloriesEaten, s.caloriesGoal),
              ]),
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: AppCard(
                    onTap: () => context.go('/steps'),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Steps', style: muted),
                      Text('${s.steps}', style: text.titleLarge),
                      bar(s.steps, s.stepsGoal),
                    ]),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppCard(
                    onTap: () => context.go('/food'),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Water', style: muted),
                      Text('${(s.waterMl / 1000).toStringAsFixed(1)} L',
                          style: text.titleLarge),
                      bar(s.waterMl, s.waterGoalMl),
                    ]),
                  ),
                ),
              ]),
            ),
            if (s.latestPr != null) ...[
              const SizedBox(height: 12),
              linkCard(
                '/progress',
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Latest PR', style: muted),
                  Text(s.latestPr!, style: text.titleSmall),
                ]),
              ),
            ],
            const SizedBox(height: 12),
            linkCard(
              '/progress',
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Body weight', style: muted),
                Text(
                    s.bodyWeightKg == null
                        ? '—'
                        : '${s.bodyWeightKg!.toStringAsFixed(1)} kg',
                    style: text.titleSmall),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
