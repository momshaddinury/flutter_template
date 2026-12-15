part of '../router.dart';

StatefulShellRoute _shellRoutes(Ref ref) {
  return StatefulShellRoute.indexedStack(
    builder: (context, state, navigationShell) {
      return NavigationShell(statefulNavigationShell: navigationShell);
    },
    branches: [
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: Routes.home.path,
            name: Routes.home.name,
            pageBuilder: (context, state) {
              return const MaterialPage(child: HomePage());
            },
            routes: [
              GoRoute(
                path: Routes.products.path,
                name: Routes.products.name,
                // Above the shell: the example owns the whole screen and
                // gets its own app bar with a back button.
                parentNavigatorKey: _rootNavigatorKey,
                pageBuilder: (context, state) =>
                    const MaterialPage(child: ProductsPage()),
              ),
            ],
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: Routes.profile.path,
            name: Routes.profile.name,
            pageBuilder: (context, state) {
              return const MaterialPage(child: ProfilePage());
            },
          ),
        ],
      ),
    ],
  );
}
