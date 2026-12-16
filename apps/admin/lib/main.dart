import 'package:flutter/material.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/di/injector.dart';
import 'core/storage/key_value_store.dart';
import 'features/authentication/presentation/auth_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  if (config.hasSecretKey) {
    throw StateError(
      'SUPABASE_ANON_KEY is a secret key. Use the anon or publishable key.',
    );
  }
  configureDependencies(config, store: await PreferencesStore.open());
  // Restored before the first route, so a reload stays on the same page.
  await getIt<AuthCubit>().restore();
  runApp(const AdminApp());
}
