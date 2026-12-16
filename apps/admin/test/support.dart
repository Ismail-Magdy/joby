import 'package:joby_admin/core/config/app_config.dart';
import 'package:joby_admin/core/data/mock_backend.dart';

/// No latency and a fixed clock, so results do not depend on the day.
final DateTime testNow = DateTime(2026, 6, 15, 12);

const AppConfig testConfig = AppConfig(
  supabaseUrl: '',
  supabaseAnonKey: '',
  mockDelay: Duration.zero,
);

MockBackend testBackend({bool signedIn = true, DateTime Function()? clock}) {
  final backend = MockBackend(testConfig, clock: clock ?? () => testNow);
  if (signedIn) backend.session = backend.admins.first;
  return backend;
}
