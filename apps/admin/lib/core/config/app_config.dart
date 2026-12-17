import 'package:equatable/equatable.dart';

/// Build-time configuration, supplied with `--dart-define-from-file`.
///
/// Everything here is compiled into public JavaScript. It must never hold a
/// secret: the API address and the OAuth client ID are both public.
class AppConfig extends Equatable {
  const AppConfig({
    this.apiUrl = 'http://localhost:8787',
    this.googleClientId = '',
    this.devSignIn = false,
  });

  factory AppConfig.fromEnvironment() {
    const apiUrl = String.fromEnvironment(
      'API_URL',
      defaultValue: 'http://localhost:8787',
    );
    return AppConfig(
      apiUrl: apiUrl.replaceAll(RegExp(r'/+$'), ''),
      googleClientId: const String.fromEnvironment('GOOGLE_CLIENT_ID'),
      devSignIn: const bool.fromEnvironment('DEV_SIGN_IN'),
    );
  }

  final String apiUrl;
  final String googleClientId;

  /// Shows the email-only sign-in. The API accepts it only when it runs on
  /// this computer in development, so it cannot open a deployed system.
  final bool devSignIn;

  /// The public address of an uploaded company logo.
  String logoUrl(String key) => '$apiUrl/v1/public/logos/$key';

  @override
  List<Object?> get props => [apiUrl, googleClientId, devSignIn];
}
