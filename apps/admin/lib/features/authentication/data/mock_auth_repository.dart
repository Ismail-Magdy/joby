import '../../../core/data/app_failure.dart';
import '../../../core/data/mock_backend.dart';
import '../../../core/storage/key_value_store.dart';
import '../domain/admin_user.dart';
import '../domain/auth_repository.dart';

/// Demo sign-in: any active administrator email with a password of eight or
/// more characters. It protects nothing and must be replaced by Supabase Auth.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._backend, this._store);

  final MockBackend _backend;
  final KeyValueStore _store;

  static const int minPasswordLength = 8;
  static const int maxAttempts = 5;
  static const Duration lockout = Duration(minutes: 1);
  static const Duration sessionLifetime = Duration(hours: 8);
  static const String storageKey = 'joby.admin.session';

  int _failures = 0;
  DateTime? _lockedUntil;

  @override
  Future<AdminUser> signIn(String email, String password) async {
    await _backend.latency();
    if (!_backend.config.demoEnabled) {
      throw const AppFailure(FailureCode.demoDisabled);
    }
    final now = _backend.clock();
    final until = _lockedUntil;
    if (until != null && now.isBefore(until)) {
      throw const AppFailure(FailureCode.tooManyAttempts);
    }
    final wanted = email.trim().toLowerCase();
    for (final admin in _backend.admins) {
      if (!admin.invited &&
          admin.email.toLowerCase() == wanted &&
          password.length >= minPasswordLength) {
        _failures = 0;
        _backend.session = admin;
        final expires = now.add(sessionLifetime).millisecondsSinceEpoch;
        await _store.write(storageKey, '${admin.id}|$expires');
        return admin;
      }
    }
    if (++_failures >= maxAttempts) {
      _failures = 0;
      _lockedUntil = now.add(lockout);
    }
    throw const AppFailure(FailureCode.invalidCredentials);
  }

  @override
  Future<AdminUser?> restore() async {
    final parts = _store.read(storageKey)?.split('|');
    if (parts == null || parts.length != 2 || !_backend.config.demoEnabled) {
      return null;
    }
    final expires = int.tryParse(parts[1]);
    if (expires != null &&
        _backend.clock().millisecondsSinceEpoch < expires) {
      for (final admin in _backend.admins) {
        if (admin.id == parts[0] && !admin.invited) {
          return _backend.session = admin;
        }
      }
    }
    await _store.remove(storageKey);
    return null;
  }

  @override
  Future<void> signOut() async {
    _backend.session = null;
    await _store.remove(storageKey);
  }

  @override
  Future<void> sendPasswordReset(String email) => _backend.latency();
}
