import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/admins/domain/admins_repository.dart';
import '../../features/admins/presentation/screens/admins_screen.dart';
import '../../features/analytics/domain/analytics_report.dart';
import '../../features/analytics/domain/analytics_repository.dart';
import '../../features/analytics/presentation/screens/analytics_screen.dart';
import '../../features/audit/domain/audit_entry.dart';
import '../../features/audit/domain/audit_repository.dart';
import '../../features/audit/presentation/screens/audit_screen.dart';
import '../../features/authentication/domain/admin_user.dart';
import '../../features/authentication/presentation/auth_cubit.dart';
import '../../features/authentication/presentation/screens/sign_in_screen.dart';
import '../../features/categories/domain/categories_repository.dart';
import '../../features/categories/domain/category.dart';
import '../../features/categories/presentation/screens/categories_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/jobs/domain/job.dart';
import '../../features/jobs/domain/jobs_repository.dart';
import '../../features/jobs/presentation/editor_cubit.dart';
import '../../features/jobs/presentation/jobs_cubit.dart';
import '../../features/jobs/presentation/screens/job_editor_screen.dart';
import '../../features/jobs/presentation/screens/jobs_screen.dart';
import '../../features/jobs/presentation/screens/review_screen.dart';
import '../../features/feedback/domain/feedback_item.dart';
import '../../features/feedback/domain/feedback_repository.dart';
import '../../features/feedback/presentation/screens/feedback_screen.dart';
import '../../features/sources/domain/job_source.dart';
import '../../features/sources/domain/sources_repository.dart';
import '../../features/sources/presentation/screens/sources_screen.dart';
import '../../l10n/app_localizations.dart';
import '../di/injector.dart';
import '../state/load_cubit.dart';
import 'app_routes.dart';

abstract final class AppRouter {
  static Route<void> onGenerateRoute(RouteSettings settings) {
    // A convenience only: the API enforces administrator access.
    final signedIn = getIt<AuthCubit>().state.user != null;
    final builder = signedIn
        ? _screen(settings)
        : (BuildContext _) => const SignInScreen();
    return MaterialPageRoute<void>(
      settings: signedIn ? settings : const RouteSettings(name: AppRoutes.signIn),
      builder: builder,
    );
  }

  static Widget _load<T>(Future<T> Function() loader, Widget child) =>
      BlocProvider<LoadCubit<T>>(
        create: (_) => LoadCubit<T>(loader)..load(),
        child: child,
      );

  static Widget _jobs(Widget child, {JobStatus? status}) =>
      BlocProvider<JobsCubit>(
        create: (_) => JobsCubit(
          getIt<JobsRepository>(),
          getIt<CategoriesRepository>(),
          initialStatus: status,
        )..load(),
        child: child,
      );

  static Widget _editor(String? id) => BlocProvider<EditorCubit>(
    create: (_) => EditorCubit(
      getIt<JobsRepository>(),
      getIt<CategoriesRepository>(),
      id,
    ),
    child: Builder(
      builder: (context) => _load<EditorData>(
        context.read<EditorCubit>().load,
        const JobEditorScreen(),
      ),
    ),
  );

  static WidgetBuilder _screen(RouteSettings settings) {
    final name = settings.name ?? '';
    if (name.startsWith(AppRoutes.editPrefix)) {
      final id = name.substring(AppRoutes.editPrefix.length);
      return (_) => _editor(id);
    }
    final argument = settings.arguments;
    return switch (name) {
      // A signed-in administrator has no use for the sign-in form.
      AppRoutes.signIn || AppRoutes.overview => (_) => _load<OverviewData>(
        () async => (
          jobs: await getIt<JobsRepository>().fetchAll(),
          week: await getIt<AnalyticsRepository>().fetch(days: 7),
        ),
        const DashboardScreen(),
      ),
      AppRoutes.jobs => (_) => _jobs(
        const JobsScreen(),
        status: argument is JobStatus ? argument : null,
      ),
      AppRoutes.newJob => (_) => _editor(null),
      AppRoutes.review => (_) => _jobs(const ReviewScreen()),
      AppRoutes.categories => (_) => _load<List<Category>>(
        getIt<CategoriesRepository>().fetchAll,
        CategoriesScreen(repository: getIt<CategoriesRepository>()),
      ),
      AppRoutes.admins => (_) => _load<List<AdminUser>>(
        getIt<AdminsRepository>().fetchAll,
        AdminsScreen(repository: getIt<AdminsRepository>()),
      ),
      AppRoutes.analytics => (_) => _load<AnalyticsReport>(
        () => getIt<AnalyticsRepository>().fetch(days: 30),
        AnalyticsScreen(repository: getIt<AnalyticsRepository>()),
      ),
      AppRoutes.sources => (_) => _load<List<JobSourceFeed>>(
        getIt<SourcesRepository>().fetchAll,
        SourcesScreen(repository: getIt<SourcesRepository>()),
      ),
      AppRoutes.feedback => (_) => _load<List<FeedbackItem>>(
        getIt<FeedbackRepository>().fetchAll,
        FeedbackScreen(repository: getIt<FeedbackRepository>()),
      ),
      AppRoutes.audit => (_) => _load<List<AuditEntry>>(
        getIt<AuditRepository>().fetchAll,
        const AuditScreen(),
      ),
      _ => (context) => Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(AppLocalizations.of(context).pageNotFound),
              TextButton(
                onPressed: () => Navigator.of(
                  context,
                ).pushReplacementNamed(AppRoutes.overview),
                child: Text(AppLocalizations.of(context).navOverview),
              ),
            ],
          ),
        ),
      ),
    };
  }
}
