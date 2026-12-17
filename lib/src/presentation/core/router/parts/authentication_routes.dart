part of '../router.dart';

List<GoRoute> _authenticationRoutes(Ref ref) {
  return [
    GoRoute(
      path: Routes.login.path,
      name: Routes.login.name,
      pageBuilder: (context, state) {
        return const MaterialPage(child: LoginPage());
      },
    ),
  ];
}
