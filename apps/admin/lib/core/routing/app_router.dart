import 'package:flutter/material.dart';

import '../../features/authentication/presentation/screens/sign_in_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../l10n/app_localizations.dart';
import 'app_routes.dart';

abstract final class AppRouter {
  static Route<void> onGenerateRoute(RouteSettings settings) {
    // There is no auth guard yet. Add one before any admin data is shown, and
    // enforce the same rule in the database: a client guard is not security.
    final WidgetBuilder builder = switch (settings.name) {
      AppRoutes.signIn => (_) => const SignInScreen(),
      AppRoutes.dashboard => (_) => const DashboardScreen(),
      _ => (context) => Scaffold(
        body: Center(child: Text(AppLocalizations.of(context).pageNotFound)),
      ),
    };
    return MaterialPageRoute<void>(settings: settings, builder: builder);
  }
}
