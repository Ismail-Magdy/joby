import '../../../core/data/app_failure.dart';
import '../../../core/data/mock_backend.dart';
import '../domain/admin_user.dart';
import '../domain/auth_repository.dart';

/// Demo sign-in: any listed administrator email with a password of eight or
/// more characters. It protects nothing and must be replaced by Supabase Auth.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._backend);

  final MockBackend _backend;

  static const int minPasswordLength = 8;

  @override
  Future<AdminUser> signIn(String email, String password) async {
    await _backend.latency();
    final wanted = email.trim().toLowerCase();
    for (final admin in _backend.admins) {
      if (admin.email.toLowerCase() == wanted &&
          password.length >= minPasswordLength) {
        _backend.session = admin;
        return admin;
      }
    }
    throw const AppFailure(FailureCode.invalidCredentials);
  }

  @override
  Future<void> signOut() async => _backend.session = null;

  @override
  Future<void> sendPasswordReset(String email) => _backend.latency();
}
