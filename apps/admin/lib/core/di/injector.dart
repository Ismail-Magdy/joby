import 'package:get_it/get_it.dart';

import '../../features/admins/data/mock_admins_repository.dart';
import '../../features/admins/domain/admins_repository.dart';
import '../../features/analytics/data/mock_analytics_repository.dart';
import '../../features/analytics/domain/analytics_repository.dart';
import '../../features/audit/data/mock_audit_repository.dart';
import '../../features/audit/domain/audit_repository.dart';
import '../../features/authentication/data/mock_auth_repository.dart';
import '../../features/authentication/domain/auth_repository.dart';
import '../../features/authentication/presentation/auth_cubit.dart';
import '../../features/categories/data/mock_categories_repository.dart';
import '../../features/categories/domain/categories_repository.dart';
import '../../features/jobs/data/mock_jobs_repository.dart';
import '../../features/jobs/domain/jobs_repository.dart';
import '../config/app_config.dart';
import '../data/mock_backend.dart';
import '../localization/locale_cubit.dart';

final GetIt getIt = GetIt.instance;

/// Registration order follows the mobile app: core services, then features.
///
/// Every repository is a sample implementation. Connecting Supabase means
/// replacing these registrations; screens depend only on the interfaces.
void configureDependencies(AppConfig config) {
  getIt
    ..registerSingleton<AppConfig>(config)
    ..registerLazySingleton<MockBackend>(() => MockBackend(config))
    ..registerLazySingleton<AuthRepository>(() => MockAuthRepository(getIt()))
    ..registerLazySingleton<JobsRepository>(() => MockJobsRepository(getIt()))
    ..registerLazySingleton<CategoriesRepository>(
      () => MockCategoriesRepository(getIt()),
    )
    ..registerLazySingleton<AdminsRepository>(
      () => MockAdminsRepository(getIt()),
    )
    ..registerLazySingleton<AnalyticsRepository>(
      () => MockAnalyticsRepository(getIt()),
    )
    ..registerLazySingleton<AuditRepository>(() => MockAuditRepository(getIt()))
    ..registerLazySingleton<AuthCubit>(() => AuthCubit(getIt()))
    ..registerFactory<LocaleCubit>(LocaleCubit.new);
}
