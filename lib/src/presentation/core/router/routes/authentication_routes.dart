import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../features/authentication/login/view/login_page.dart';
import '../routes.dart';

List<GoRoute> authenticationRoutes(Ref ref) {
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
