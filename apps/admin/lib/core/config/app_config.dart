import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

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
    this.demoEnabled = true,
  });

  factory AppConfig.fromEnvironment() => const AppConfig(
    supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
    supabaseAnonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
    mockState: String.fromEnvironment('MOCK_STATE'),
    // The demo sign-in protects nothing, so a release build refuses it unless
    // someone asks for it on purpose.
    demoEnabled: !kReleaseMode || bool.fromEnvironment('ALLOW_DEMO'),
  );

  final String supabaseUrl;
  final String supabaseAnonKey;

  /// `empty` or `error`, to review those states with sample data.
  final String mockState;

  /// Simulated network latency, so loading states are visible.
  final Duration mockDelay;

  final bool demoEnabled;

  bool get hasBackend => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// True when the key would bypass row level security if it shipped.
  bool get hasSecretKey {
    if (supabaseAnonKey.startsWith('sb_secret_')) return true;
    final parts = supabaseAnonKey.split('.');
    if (parts.length != 3) return false;
    try {
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final claims = jsonDecode(payload);
      return claims is Map && claims['role'] == 'service_role';
    } on FormatException {
      return false;
    }
  }

  @override
  List<Object?> get props => [
    supabaseUrl,
    supabaseAnonKey,
    mockState,
    mockDelay,
    demoEnabled,
  ];
}
