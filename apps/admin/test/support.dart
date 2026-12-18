import 'package:get_it/get_it.dart';
import 'package:joby_admin/core/config/app_config.dart';
import 'package:joby_admin/core/storage/key_value_store.dart';
import 'package:joby_admin/features/admins/domain/admins_repository.dart';
import 'package:joby_admin/features/analytics/domain/analytics_repository.dart';
import 'package:joby_admin/features/audit/domain/audit_repository.dart';
import 'package:joby_admin/features/authentication/domain/auth_repository.dart';
import 'package:joby_admin/features/categories/domain/categories_repository.dart';
import 'package:joby_admin/features/jobs/domain/jobs_repository.dart';
import 'package:joby_admin/features/feedback/domain/feedback_repository.dart';
import 'package:joby_admin/features/sources/domain/sources_repository.dart';

import 'fakes/fake_config.dart';
import 'fakes/mock_admins_repository.dart';
import 'fakes/mock_analytics_repository.dart';
import 'fakes/mock_audit_repository.dart';
import 'fakes/mock_auth_repository.dart';
import 'fakes/mock_backend.dart';
import 'fakes/mock_categories_repository.dart';
import 'fakes/mock_jobs_repository.dart';
import 'fakes/mock_feedback_repository.dart';
import 'fakes/mock_sources_repository.dart';

/// No latency and a fixed clock, so results do not depend on the day.
final DateTime testNow = DateTime(2026, 6, 15, 12);

/// The email form is how tests sign in.
const AppConfig testConfig = AppConfig(devSignIn: true);

MockBackend testBackend({bool signedIn = true, DateTime Function()? clock}) {
  final backend = MockBackend(const FakeConfig(), clock: clock ?? () => testNow);
  if (signedIn) backend.session = backend.admins.first;
  return backend;
}

/// Registers the in-memory repositories in place of the API ones.
void registerFakeData(GetIt getIt) {
  getIt
    ..registerLazySingleton<MockBackend>(
      () => MockBackend(const FakeConfig()),
    )
    ..registerLazySingleton<AuthRepository>(
      () => MockAuthRepository(getIt(), getIt<KeyValueStore>()),
    )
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
    ..registerLazySingleton<FeedbackRepository>(
      () => MockFeedbackRepository(getIt()),
    )
    ..registerLazySingleton<SourcesRepository>(
      () => MockSourcesRepository(getIt()),
    );
}
