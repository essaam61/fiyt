import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import 'onboarding_about_you_page.dart';

/// Saves the onboarding answers locally (they sync later), then opens Home.
class OnboardingRoute extends ConsumerWidget {
  const OnboardingRoute({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => OnboardingAboutYouPage(
        onContinue: (d) async {
          final profile = ref.read(profileRepositoryProvider);
          await profile.saveProfile(
            heightCm: d.heightCm,
            weightKg: d.weightKg,
            birthDate: d.birthDate,
            sex: d.sex,
            activity: d.activity,
            goal: d.goal,
            bodyFatPct: d.bodyFatPct,
            energy: d.energy,
          );
          await profile.saveTargets(calories: d.targetKcal);
          await ref.read(weightRepositoryProvider).log(d.weightKg);
          ref.invalidate(profileExistsProvider);
          if (context.mounted) context.go('/home');
        },
      );
}
