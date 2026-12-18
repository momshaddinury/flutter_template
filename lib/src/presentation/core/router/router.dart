import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/extensions/riverpod_extensions.dart';
import '../widgets/not_found_page.dart';
import 'redirect_gate.dart';
import 'router_state/router_state_provider.dart';
import 'routes.dart';
import 'routes/authentication_routes.dart';
import 'routes/on_boarding_routes.dart';
import 'routes/shell_routes.dart';

part 'router.g.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'Root');

@Riverpod(keepAlive: true)
GoRouter goRouter(Ref ref) {
  final refresh = ref.asListenable(routerStateProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    debugLogDiagnostics: true,
    refreshListenable: refresh,
    initialLocation: Routes.splash.path,
    redirect: (context, state) =>
        RedirectGate.redirect(state.uri.path, ref.read(routerStateProvider)),
    errorBuilder: (context, state) => NotFoundPage(uri: state.uri),
    routes: [
      ...onboardingRoutes(ref),
      ...authenticationRoutes(ref),
      shellRoutes(ref),
    ],
  );
}
