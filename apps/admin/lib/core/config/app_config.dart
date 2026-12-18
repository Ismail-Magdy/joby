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
    this.version = 'dev',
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
      version: const String.fromEnvironment('APP_VERSION', defaultValue: 'dev'),
    );
  }

  final String apiUrl;
  final String googleClientId;

  /// Shows the email-only sign-in. The API accepts it only when it runs on
  /// this computer in development, so it cannot open a deployed system.
  final bool devSignIn;

  /// `1.0.0+20261218.1245`: the release number and the time of the deployment.
  /// `dev` outside a deployment. Public, like everything else here.
  final String version;

  /// The release number, e.g. `v1.0.0`.
  String get versionName =>
      version == 'dev' ? 'dev' : 'v${version.split('+').first}';

  /// The deployment time, e.g. `20261218.1245`. Empty outside a deployment.
  String get versionBuild =>
      version.contains('+') ? version.split('+').last : '';

  /// The public address of an uploaded company logo.
  String logoUrl(String key) => '$apiUrl/v1/public/logos/$key';

  @override
  List<Object?> get props => [apiUrl, googleClientId, devSignIn, version];
}
