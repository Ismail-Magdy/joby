import "dart:ui";

import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import 'package:flutter_dotenv/flutter_dotenv.dart';
import "package:flutter_screenutil/flutter_screenutil.dart";
import "package:joby/core/di/dependency_injection.dart";
import "package:joby/core/errors/error_handler.dart";
import "package:joby/core/helpers/app_logger.dart";
import "package:joby/core/helpers/app_observers.dart";
import "package:joby/core/helpers/constants.dart";
import "package:joby/core/helpers/shared_prefrences_helper.dart";
import "package:joby/core/routes/app_router.dart";
import "package:joby/core/routes/routes.dart";
import "package:joby/core/services/app_config_service.dart";
import "package:joby/joby_app.dart";
import "package:supabase_flutter/supabase_flutter.dart";

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Debug logging
  AppLogger.info("APP", "App starting");
  Bloc.observer = AppBlocObserver();

  FlutterError.onError = (details) {
    AppLogger.error(
      "FLUTTER",
      "Uncaught Flutter error: ${details.exceptionAsString()}",
      details.exception,
      details.stack,
    );
    FlutterError.presentError(details);
  };

  PlatformDispatcher.instance.onError = (error, stackTrace) {
    AppLogger.error("UNCAUGHT", "Uncaught async error", error, stackTrace);
    return true;
  };

  await SystemChrome.setPreferredOrientations([.portraitUp]);

  // Load Environment Variables
  await dotenv.load(fileName: ".env");

  // Initialize Supabase
  await Supabase.initialize(
    url: dotenv.env["SUPABASE_URL"]!,
    publishableKey: dotenv.env["SUPABASE_ANON_KEY"]!,
  );
  AppLogger.success("APP", "Supabase initialized");

  Supabase.instance.client.auth.onAuthStateChange.listen(
    (data) => AppLogger.info(
      "AUTH",
      "Auth state changed: ${data.event.name} (user=${data.session?.user.email ?? "none"})",
    ),
    onError: (Object error, StackTrace stackTrace) =>
        AppLogger.error("AUTH", "Auth state stream error", error, stackTrace),
  );

  // Initialize GetIt service locator
  await initGetIt();

  // Determine initial route from session state
  String initialRoute = Routes.onBoardingScreen;
  bool isBannedOnStartup = false;

  var session = Supabase.instance.client.auth.currentSession;
  if (session != null) {
    try {
      await Supabase.instance.client.auth.getUser();
    } on AuthException catch (e) {
      if (ErrorHandler.isBannedAuthError(e)) {
        isBannedOnStartup = true;
        await Supabase.instance.client.auth.signOut();
        session = null;
        initialRoute = Routes.authScreen;
      }
    } catch (_) {
      // Fail open on network error so offline mode still works
    }
  }

  AppLogger.info(
    "APP",
    "Saved session: ${session != null ? "yes (${session.user.email})" : "no"}",
  );
  if (session != null) {
    final userType = await SharedPrefHelper.getString(AppConstants.userTypeKey);
    AppLogger.info("APP", "Saved user type: $userType");

    if (userType == "company") {
      bool isCompanyInfoCompleted = false;
      try {
        final managerData = await Supabase.instance.client
            .from("companies")
            .select("id")
            .eq("id", session.user.id)
            .maybeSingle();

        if (managerData != null) {
          isCompanyInfoCompleted = true;
          // Sync shared preferences just in case
          await SharedPrefHelper.setData(
            AppConstants.isCompanyInfoCompletedKey,
            true,
          );
        }
      } catch (error, stackTrace) {
        AppLogger.error(
          "APP",
          "Company lookup failed, using cache",
          error,
          stackTrace,
        );
        // Fallback to shared preferences if network error
        isCompanyInfoCompleted = await SharedPrefHelper.getBool(
          AppConstants.isCompanyInfoCompletedKey,
        );
      }

      if (isCompanyInfoCompleted == true) {
        initialRoute = Routes.companyRootScreen;
      } else {
        initialRoute = Routes.companyInfoScreen;
      }
    } else {
      bool isInfoCompleted = false;
      try {
        final userData = await Supabase.instance.client
            .from("seekers")
            .select("id, name")
            .eq("id", session.user.id)
            .maybeSingle();

        if (userData != null && userData["name"] != null) {
          isInfoCompleted = true;
          // Sync shared preferences
          await SharedPrefHelper.setData(
            AppConstants.isUserInfoCompletedKey,
            true,
          );
        }
      } catch (error, stackTrace) {
        AppLogger.error(
          "APP",
          "Seeker lookup failed, using cache",
          error,
          stackTrace,
        );
        // Fallback to shared preferences if network error
        isInfoCompleted = await SharedPrefHelper.getBool(
          AppConstants.isUserInfoCompletedKey,
        );
      }

      if (isInfoCompleted == true) {
        initialRoute = Routes.userRootScreen;
      } else {
        initialRoute = Routes.userInfoScreen;
      }
    }
  }

  final appConfigResult = await AppConfigService.checkAppConfig(
    Supabase.instance.client,
  );

  await ScreenUtil.ensureScreenSize();

  AppLogger.info("APP", "Initial route: $initialRoute");

  runApp(
    JobyApp(
      appRouter: AppRouter(),
      initialRoute: initialRoute,
      appConfigResult: appConfigResult,
      isBannedOnStartup: isBannedOnStartup,
    ),
  );
}
