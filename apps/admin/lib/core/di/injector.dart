import 'package:get_it/get_it.dart';

import '../config/app_config.dart';
import '../localization/locale_cubit.dart';

final GetIt getIt = GetIt.instance;

/// Registration order follows the mobile app: core services, then features.
void configureDependencies(AppConfig config) {
  getIt.registerSingleton<AppConfig>(config);
  getIt.registerFactory<LocaleCubit>(LocaleCubit.new);
}
