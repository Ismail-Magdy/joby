import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import 'core/di/injector.dart';
import 'core/localization/locale_cubit.dart';
import 'core/routing/app_router.dart';
import 'core/routing/app_routes.dart';
import 'features/authentication/presentation/auth_cubit.dart';
import 'features/authentication/presentation/session_guard.dart';
import 'l10n/app_localizations.dart';

class AdminApp extends StatefulWidget {
  const AdminApp({super.key});

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LocaleCubit>(create: (_) => getIt<LocaleCubit>()),
        // The session outlives any one screen, so the provider never closes it.
        BlocProvider<AuthCubit>.value(value: getIt<AuthCubit>()),
      ],
      child: BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) => MaterialApp(
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          debugShowCheckedModeBanner: false,
          navigatorKey: _navigatorKey,
          builder: (context, child) => SessionGuard(
            navigatorKey: _navigatorKey,
            child: child ?? const SizedBox.shrink(),
          ),
          theme: JobyTheme.light,
          // Text direction (RTL/LTR) follows the locale.
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          initialRoute: AppRoutes.signIn,
          onGenerateInitialRoutes: (name) => [
            AppRouter.onGenerateRoute(RouteSettings(name: name)),
          ],
          onGenerateRoute: AppRouter.onGenerateRoute,
        ),
      ),
    );
  }
}
