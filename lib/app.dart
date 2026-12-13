import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/theme/app_theme.dart';
import 'features/home/ui/home_page.dart';
import 'features/onboarding/ui/onboarding_route.dart';
import 'features/onboarding/ui/startup_gate.dart';
import 'shared/widgets/placeholder_page.dart';

GoRoute _route(String path, Widget page) =>
    GoRoute(path: path, builder: (_, __) => page);

final _router = GoRouter(
  initialLocation: '/',
  routes: [
    _route('/', const StartupGate()),
    _route('/onboarding', const OnboardingRoute()),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [_route('/home', const HomePage())]),
        StatefulShellBranch(routes: [_route('/workout', const PlaceholderPage('Workout'))]),
        StatefulShellBranch(routes: [_route('/food', const PlaceholderPage('Food'))]),
        StatefulShellBranch(routes: [_route('/cardio', const PlaceholderPage('Cardio'))]),
        StatefulShellBranch(routes: [_route('/steps', const PlaceholderPage('Steps'))]),
        StatefulShellBranch(routes: [_route('/progress', const PlaceholderPage('Progress'))]),
      ],
    ),
  ],
);

class FitnessApp extends StatelessWidget {
  const FitnessApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Fitness',
        theme: buildAppTheme(),
        routerConfig: _router,
      );
}

/// Bottom navigation: Home, Workout, Food, Cardio, Steps, Progress.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const _tabs = [
    (Icons.home_outlined, Icons.home, 'Home'),
    (Icons.fitness_center_outlined, Icons.fitness_center, 'Workout'),
    (Icons.restaurant_outlined, Icons.restaurant, 'Food'),
    (Icons.directions_run_outlined, Icons.directions_run, 'Cardio'),
    (Icons.directions_walk_outlined, Icons.directions_walk, 'Steps'),
    (Icons.show_chart_outlined, Icons.show_chart, 'Progress'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        body: shell,
        bottomNavigationBar: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: AppColors.surface,
            indicatorColor: AppColors.prussian,
            labelTextStyle: WidgetStatePropertyAll(
                Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 11)),
          ),
          child: NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: (i) =>
                shell.goBranch(i, initialLocation: i == shell.currentIndex),
            destinations: [
              for (final (icon, selected, label) in _tabs)
                NavigationDestination(
                  icon: Icon(icon),
                  selectedIcon: Icon(selected),
                  label: label,
                ),
            ],
          ),
        ),
      );
}
