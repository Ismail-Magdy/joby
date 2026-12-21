import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby/core/routes/routes.dart';
import 'package:joby/core/di/dependency_injection.dart';
import 'package:joby/core/widgets/unknown_route_screen.dart';
import 'package:joby/features/common/forgot_password/manager/forgot_password_cubit.dart';
import 'package:joby/features/common/forgot_password/presentation/screens/forgot_password_screen.dart';
import 'package:joby/features/common/forgot_password/presentation/screens/update_password_screen.dart';
import 'package:joby/features/common/on_boarding/presentation/screens/on_boarding_screen.dart';
import 'package:joby/features/common/on_boarding/manager/on_boarding_cubit.dart';
import 'package:joby/features/common/auth/presentation/screens/auth_screen.dart';
import 'package:joby/features/common/auth/manager/auth_cubit.dart';
import 'package:joby/features/company/company_info/manager/company_info_cubit.dart';
import 'package:joby/features/company/company_info/presentation/screens/company_info_screen.dart';
import 'package:joby/features/company/home/manager/company_home_cubit.dart';
import 'package:joby/features/company/home/presentation/screens/company_home_screen.dart';
import 'package:joby/features/company/root/screens/company_root_screen.dart';
import 'package:joby/features/company/settings_company/manager/company_settings_cubit.dart';
import 'package:joby/features/common/about_us/screens/about_us_screen.dart';
import 'package:joby/features/common/feed_back/presentation/screens/feed_back_screen.dart';
import 'package:joby/features/users/company_view/presentation/screens/company_view_screen.dart';
import 'package:joby/features/users/settings_users/manager/settings_users_cubit.dart';
import 'package:joby/features/users/settings_users/presentation/screens/settings_users_screen.dart.dart';
import 'package:joby/features/users/profile_views/manager/profile_views_cubit.dart';
import 'package:joby/features/users/user_info/data/models/user_info_model.dart';
import '../../features/common/feed_back/manager/feed_back_cubit.dart';
import '../../features/users/edit_profile/manager/edit_profile_cubit.dart';
import '../../features/users/edit_profile/presentation/screens/edit_profile_screen.dart';
import '../../features/users/home/manager/user_home_cubit.dart';
import '../../features/users/root/screens/user_root_screen.dart';
import '../../features/users/user_info/manager/user_info_cubit.dart';
import '../../features/users/user_info/presentation/screens/user_info_screen.dart';
import '../../features/users/points/manager/points_cubit.dart';
import '../../features/users/points/presentation/screens/points_screen.dart';
import '../../features/users/streak/manager/streak_cubit.dart';
import '../../features/users/games/manager/games_cubit.dart';
import '../../features/users/games/presentation/screens/games_hub_screen.dart';
import '../../features/users/games/presentation/screens/spin_wheel_game_screen.dart';
import '../../features/users/games/presentation/screens/catch_logo_game_screen.dart';
import '../../features/users/games/presentation/screens/memory_match_game_screen.dart';
import '../../features/users/games/presentation/screens/logo_puzzle_game_screen.dart';

class AppRouter {
  Route? generateRoute(RouteSettings settings) {
    // Intercept Supabase Email Verification Deep Links
    if (settings.name != null &&
        (settings.name!.contains("code=") ||
            settings.name!.contains("login-callback"))) {
      return MaterialPageRoute(
        // Don't keep the real link as the name: it contains the auth code.
        settings: const RouteSettings(name: "auth-deep-link"),
        builder: (_) => BlocProvider<AuthCubit>(
          create: (context) => getIt<AuthCubit>(),
          child: const AuthScreen(isDeepLink: true),
        ),
      );
    }
    //

    switch (settings.name) {
      //// Job Seeker Part

      /// OnBoarding Screen
      case Routes.onBoardingScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BlocProvider<OnBoardingCubit>(
            create: (context) => getIt<OnBoardingCubit>(),
            child: const OnBoardingScreen(),
          ),
        );

      /// Auth Screen
      case Routes.authScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BlocProvider<AuthCubit>(
            create: (context) => getIt<AuthCubit>(),
            child: const AuthScreen(),
          ),
        );

      /// Forgot Password Screen
      case Routes.forgotPasswordScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BlocProvider<ForgotPasswordCubit>(
            create: (context) => getIt<ForgotPasswordCubit>(),
            child: const ForgotPasswordScreen(),
          ),
        );

      /// Update Password Screen (Recovery Deep Link)
      case Routes.updatePasswordScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const UpdatePasswordScreen(),
        );

      /// User Info Screen
      case Routes.userInfoScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BlocProvider<UserInfoCubit>(
            create: (context) => getIt<UserInfoCubit>(),
            child: const UserInfoScreen(),
          ),
        );

      /// User Root Screen
      case Routes.userRootScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider<UserHomeCubit>(
                create: (context) => getIt<UserHomeCubit>(),
              ),
              BlocProvider<PointsCubit>(
                create: (context) => getIt<PointsCubit>(),
              ),
              BlocProvider<StreakCubit>(
                create: (context) => getIt<StreakCubit>(),
              ),
              BlocProvider<ProfileViewsCubit>(
                create: (context) => getIt<ProfileViewsCubit>(),
              ),
              BlocProvider<SettingsUsersCubit>(
                create: (context) =>
                    getIt<SettingsUsersCubit>()..loadSettings(),
              ),
            ],
            child: const UserRootScreen(),
          ),
        );

      /// Edit Profile Screen
      case Routes.editProfileScreen:
        final userInfo = settings.arguments as UserInfoModel?;
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BlocProvider(
            create: (context) => getIt<EditProfileCubit>(),
            child: EditProfileScreen(currentUserInfo: userInfo),
          ),
        );

      /// About Us Screen
      case Routes.aboutUsScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const AboutUsScreen(),
        );

      /// Users Profile Screen
      case Routes.settingsUsersScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BlocProvider<SettingsUsersCubit>(
            create: (context) => getIt<SettingsUsersCubit>()..loadSettings(),
            child: const SettingsUsersScreen(),
          ),
        );

      /// Advice & Feedback Screen
      case Routes.feedBackScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BlocProvider<FeedBackCubit>(
            create: (context) => getIt<FeedBackCubit>(),
            child: const FeedBackScreen(),
          ),
        );

      /// Points Screen
      case Routes.pointsScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const PointsScreen(),
        );

      /// Games Hub Screen
      case Routes.gamesHubScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider<GamesCubit>(
                create: (context) => getIt<GamesCubit>(),
              ),
              BlocProvider<UserHomeCubit>(
                create: (context) => getIt<UserHomeCubit>()..getUserData(),
              ),
            ],
            child: const GamesHubScreen(),
          ),
        );

      /// Spin Wheel Game Screen
      case Routes.spinWheelGameScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider<GamesCubit>(
                create: (context) => getIt<GamesCubit>()..loadGames(),
              ),
              BlocProvider<UserHomeCubit>(
                create: (context) => getIt<UserHomeCubit>()..getUserData(),
              ),
            ],
            child: const SpinWheelGameScreen(),
          ),
        );

      /// Catch Logo Game Screen
      case Routes.catchLogoGameScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider<GamesCubit>(
                create: (context) => getIt<GamesCubit>()..loadGames(),
              ),
              BlocProvider<UserHomeCubit>(
                create: (context) => getIt<UserHomeCubit>()..getUserData(),
              ),
            ],
            child: const CatchLogoGameScreen(),
          ),
        );

      /// Memory Match Game Screen
      case Routes.memoryMatchGameScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider<GamesCubit>(
                create: (context) => getIt<GamesCubit>()..loadGames(),
              ),
              BlocProvider<UserHomeCubit>(
                create: (context) => getIt<UserHomeCubit>()..getUserData(),
              ),
            ],
            child: const MemoryMatchGameScreen(),
          ),
        );

      /// Logo Puzzle Game Screen
      case Routes.logoPuzzleGameScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider<GamesCubit>(
                create: (context) => getIt<GamesCubit>()..loadGames(),
              ),
              BlocProvider<UserHomeCubit>(
                create: (context) => getIt<UserHomeCubit>()..getUserData(),
              ),
            ],
            child: const LogoPuzzleGameScreen(),
          ),
        );

      //// Company Part

      /// Company Info Screen
      case Routes.companyInfoScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BlocProvider<CompanyInfoCubit>(
            create: (context) => getIt<CompanyInfoCubit>(),
            child: const CompanyInfoScreen(),
          ),
        );

      /// Company Home Screen
      case Routes.companyHomeScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const CompanyHomeScreen(),
        );

      /// Company Root Screen
      case Routes.companyRootScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider<CompanyHomeCubit>(
                create: (context) => getIt<CompanyHomeCubit>(),
              ),
              BlocProvider<CompanySettingsCubit>(
                create: (context) =>
                    getIt<CompanySettingsCubit>()..loadSettings(),
              ),
            ],
            child: const CompanyRootScreen(),
          ),
        );

      /// Company Vieew Screen
      case Routes.companyViewScreen:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const CompanyViewScreen(),
        );

      /// Default Case
      default:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => UnknownRouteScreen(),
        );
    }
  }
}
