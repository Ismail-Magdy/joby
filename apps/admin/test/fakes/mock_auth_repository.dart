import 'package:joby_admin/core/data/app_failure.dart';
import 'package:joby_admin/core/storage/key_value_store.dart';
import 'package:joby_admin/features/authentication/domain/admin_user.dart';
import 'package:joby_admin/features/authentication/domain/auth_repository.dart';

import 'mock_backend.dart';

/// Any active administrator address signs in. Real verification is the API's
/// job and is tested there (`apps/api/test`).
class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._backend, this._store);

  final MockBackend _backend;
  final KeyValueStore _store;

  static const String storageKey = 'joby.test.session';

  @override
  Future<AdminUser> signInForDevelopment(String email) async {
    await _backend.latency();
    final wanted = email.trim().toLowerCase();
    for (final admin in _backend.admins) {
      if (!admin.invited && admin.email.toLowerCase() == wanted) {
        _backend.session = admin;
        await _store.write(storageKey, admin.id);
        return admin;
      }
    }
    throw const AppFailure(FailureCode.notAnAdmin);
  }

  @override
  Future<AdminUser> signInWithGoogle(String idToken) =>
      signInForDevelopment(idToken);

  @override
  Future<AdminUser?> restore() async {
    final id = _store.read(storageKey);
    for (final admin in _backend.admins) {
      if (admin.id == id) return _backend.session = admin;
    }
    return null;
  }

  @override
  Future<void> signOut() async {
    _backend.session = null;
    await _store.remove(storageKey);
  }
}
