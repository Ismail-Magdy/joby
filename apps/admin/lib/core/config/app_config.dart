import 'package:equatable/equatable.dart';

/// Build-time configuration, supplied with `--dart-define-from-file`.
///
/// Everything here is compiled into public JavaScript. Only the project URL and
/// the anon/publishable key belong here, never a service role key.
class AppConfig extends Equatable {
  const AppConfig({required this.supabaseUrl, required this.supabaseAnonKey});

  factory AppConfig.fromEnvironment() => const AppConfig(
    supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
    supabaseAnonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
  );

  final String supabaseUrl;
  final String supabaseAnonKey;

  bool get hasBackend => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  @override
  List<Object?> get props => [supabaseUrl, supabaseAnonKey];
}
