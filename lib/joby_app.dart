import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_offline/flutter_offline.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:joby/core/helpers/app_observers.dart';
import 'package:joby/core/routes/app_router.dart';
import 'package:joby/core/routes/routes.dart';
import 'package:joby/core/services/app_config_service.dart';
import 'package:joby/core/widgets/app_config_gate.dart';
import 'package:joby/core/widgets/custom_feedback_dialog.dart';
import 'package:joby/core/widgets/offline_mode_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class JobyApp extends StatefulWidget {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  const JobyApp({
    super.key,
    required this.appRouter,
    required this.initialRoute,
    this.appConfigResult = const AppConfigCheckResult.ok(),
    this.isBannedOnStartup = false,
  });
  final AppRouter appRouter;
  final String initialRoute;
  final AppConfigCheckResult appConfigResult;
  final bool isBannedOnStartup;

  @override
  State<JobyApp> createState() => _JobyAppState();
}

class _JobyAppState extends State<JobyApp> {
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (data.event == .passwordRecovery) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          JobyApp.navigatorKey.currentState?.pushNamedAndRemoveUntil(
            Routes.updatePasswordScreen,
            (_) => false,
          );
        });
      }
    });

    if (widget.isBannedOnStartup) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = JobyApp.navigatorKey.currentContext;
        if (ctx != null) {
          CustomFeedbackDialog.showError(
            ctx,
            title: "Account Suspended",
            message: "Your Account Has Been Suspended By The Administrator",
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      //
      designSize: const Size(366, 815),
      minTextAdapt: true,
      splitScreenMode: true,
      //
      builder: (context, child) => GestureDetector(
        //
        onTap: () => FocusScope.of(context).unfocus(),
        //
        child: MaterialApp(
          navigatorKey: JobyApp.navigatorKey,
          //
          theme: ThemeData(useMaterial3: true, fontFamily: "Poppins"),
          //
          initialRoute: widget.initialRoute,
          onGenerateRoute: widget.appRouter.generateRoute,
          navigatorObservers: [AppRouteObserver()],
          //
          debugShowCheckedModeBanner: false,
          //
          // Global offline & remote config overlay
          builder: (context, child) {
            return AppConfigGate(
              initialResult: widget.appConfigResult,
              child: OfflineBuilder(
                connectivityBuilder: (context, value, offlineChild) {
                  final bool isConnected = !value.contains(
                    ConnectivityResult.none,
                  );
                  return Stack(
                    children: [
                      // Current screen (always rendered underneath)
                      child!,
                      //
                      // Full-screen offline overlay
                      if (!isConnected) OfflineModeWidget(),
                      //
                    ],
                  );
                },
                child: const SizedBox.shrink(),
              ),
            );
          },
          //
        ),
      ),
    );
  }
}
