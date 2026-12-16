import 'admin_user.dart';

abstract interface class AuthRepository {
  Future<AdminUser> signIn(String email, String password);

  /// The administrator from an earlier visit, or `null` when there is no valid
  /// session.
  Future<AdminUser?> restore();

  Future<void> signOut();

  /// Must answer the same way whether or not the email is registered.
  Future<void> sendPasswordReset(String email);
}
