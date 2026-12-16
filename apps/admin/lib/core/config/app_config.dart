import 'package:equatable/equatable.dart';

/// Build-time configuration, supplied with `--dart-define-from-file`.
///
/// Everything here is compiled into public JavaScript. Only the project URL and
/// the anon/publishable key belong here, never a service role key.
class AppConfig extends Equatable {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    this.mockState = '',
    this.mockDelay = const Duration(milliseconds: 350),
  });

  factory AppConfig.fromEnvironment() => const AppConfig(
    supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
    supabaseAnonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
    mockState: String.fromEnvironment('MOCK_STATE'),
  );

  final String supabaseUrl;
  final String supabaseAnonKey;

  /// `empty` or `error`, to review those states with sample data.
  final String mockState;

  /// Simulated network latency, so loading states are visible.
  final Duration mockDelay;

  bool get hasBackend => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  @override
  List<Object?> get props => [supabaseUrl, supabaseAnonKey, mockState, mockDelay];
}
