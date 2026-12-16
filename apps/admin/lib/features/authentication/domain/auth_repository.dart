import 'admin_user.dart';

abstract interface class AuthRepository {
  Future<AdminUser> signIn(String email, String password);

  Future<void> signOut();

  /// Must answer the same way whether or not the email is registered.
  Future<void> sendPasswordReset(String email);
}
