import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../features/onboarding/view/onboarding_page.dart';
import '../../../features/splash/view/splash_page.dart';
import '../../widgets/startup/startup_widget.dart';
import '../routes.dart';

List<GoRoute> onboardingRoutes(Ref ref) {
  return [
    GoRoute(
      path: Routes.splash.path,
      name: Routes.splash.name,
      pageBuilder: (context, state) {
        return const NoTransitionPage(
          child: StartupWidget(loading: SplashPage(), loaded: SplashPage()),
        );
      },
    ),
    GoRoute(
      path: Routes.onboarding.path,
      name: Routes.onboarding.name,
      pageBuilder: (context, state) {
        return const MaterialPage(child: OnboardingPage());
      },
    ),
  ];
}
