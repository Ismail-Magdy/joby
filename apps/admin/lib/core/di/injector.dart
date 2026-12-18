import 'package:get_it/get_it.dart';

import '../../features/admins/data/api_admins_repository.dart';
import '../../features/admins/domain/admins_repository.dart';
import '../../features/analytics/data/api_analytics_repository.dart';
import '../../features/analytics/domain/analytics_repository.dart';
import '../../features/audit/data/api_audit_repository.dart';
import '../../features/audit/domain/audit_repository.dart';
import '../../features/authentication/data/api_auth_repository.dart';
import '../../features/authentication/domain/auth_repository.dart';
import '../../features/authentication/presentation/auth_cubit.dart';
import '../../features/categories/data/api_categories_repository.dart';
import '../../features/categories/domain/categories_repository.dart';
import '../../features/jobs/data/api_jobs_repository.dart';
import '../../features/jobs/data/device_logo_picker.dart';
import '../../features/jobs/data/device_pdf_picker.dart';
import '../../features/jobs/domain/jobs_repository.dart';
import '../../features/jobs/domain/logo.dart';
import '../../features/jobs/domain/pdf_import.dart';
import '../../features/feedback/data/api_feedback_repository.dart';
import '../../features/feedback/domain/feedback_repository.dart';
import '../../features/sources/data/api_sources_repository.dart';
import '../../features/sources/domain/sources_repository.dart';
import '../config/app_config.dart';
import '../data/api_client.dart';
import '../localization/locale_cubit.dart';
import '../storage/key_value_store.dart';

final GetIt getIt = GetIt.instance;

/// Registers the repositories. Tests pass their own.
typedef DataRegistration = void Function(GetIt getIt);

void registerApiData(GetIt getIt) {
  getIt
    ..registerLazySingleton<ApiClient>(() {
      final api = ApiClient(
        baseUrl: getIt<AppConfig>().apiUrl,
        store: getIt<KeyValueStore>(),
      );
      api.onSessionExpired = () => getIt<AuthCubit>().expire();
      return api;
    })
    ..registerLazySingleton<AuthRepository>(() => ApiAuthRepository(getIt()))
    ..registerLazySingleton<JobsRepository>(() => ApiJobsRepository(getIt()))
    ..registerLazySingleton<CategoriesRepository>(
      () => ApiCategoriesRepository(getIt()),
    )
    ..registerLazySingleton<AdminsRepository>(
      () => ApiAdminsRepository(getIt()),
    )
    ..registerLazySingleton<AnalyticsRepository>(
      () => ApiAnalyticsRepository(getIt()),
    )
    ..registerLazySingleton<AuditRepository>(() => ApiAuditRepository(getIt()))
    ..registerLazySingleton<FeedbackRepository>(
      () => ApiFeedbackRepository(getIt()),
    )
    ..registerLazySingleton<SourcesRepository>(
      () => ApiSourcesRepository(getIt()),
    );
}

/// Registration order follows the mobile app: core services, then features.
/// Screens depend only on the repository interfaces.
void configureDependencies(
  AppConfig config, {
  KeyValueStore? store,
  LogoPicker? logoPicker,
  PdfPicker? pdfPicker,
  DataRegistration data = registerApiData,
}) {
  getIt
    ..registerSingleton<AppConfig>(config)
    ..registerSingleton<KeyValueStore>(store ?? MemoryStore())
    ..registerSingleton<LogoPicker>(logoPicker ?? DeviceLogoPicker())
    ..registerSingleton<PdfPicker>(pdfPicker ?? DevicePdfPicker());
  data(getIt);
  getIt
    ..registerLazySingleton<AuthCubit>(() => AuthCubit(getIt()))
    ..registerFactory<LocaleCubit>(() => LocaleCubit(getIt()));
}
