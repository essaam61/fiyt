import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';

/// First screen: sends new users to onboarding and returning users to Home.
class StartupGate extends ConsumerWidget {
  const StartupGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const loading = Scaffold(body: Center(child: CircularProgressIndicator()));
    return ref.watch(profileExistsProvider).when(
          data: (exists) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) context.go(exists ? '/home' : '/onboarding');
            });
            return loading;
          },
          loading: () => loading,
          error: (e, _) => Scaffold(body: Center(child: Text('Startup failed: $e'))),
        );
  }
}
