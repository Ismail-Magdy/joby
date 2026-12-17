import 'admin_user.dart';

/// Only addresses on the administrator list get a session. There are no
/// passwords: identity comes from Google.
abstract interface class AuthRepository {
  /// Exchanges a Google ID token for a session.
  Future<AdminUser> signInWithGoogle(String idToken);

  /// Email only, for development on this computer.
  Future<AdminUser> signInForDevelopment(String email);

  /// The administrator from an earlier visit, or `null` when there is no valid
  /// session.
  Future<AdminUser?> restore();

  Future<void> signOut();
}
