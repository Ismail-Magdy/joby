import '../../../core/data/api_client.dart';
import '../../../core/data/app_failure.dart';
import '../../../core/data/json.dart';
import '../domain/admin_user.dart';
import '../domain/auth_repository.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._api);

  final ApiClient _api;

  @override
  Future<AdminUser> signInWithGoogle(String idToken) =>
      _start('/v1/auth/google', {'idToken': idToken});

  @override
  Future<AdminUser> signInForDevelopment(String email) =>
      _start('/v1/auth/dev', {'email': email.trim().toLowerCase()});

  Future<AdminUser> _start(String path, Object body) async {
    // An old session must not be sent with the new sign-in.
    await _api.clearToken();
    final response = await _api.post(path, body);
    await _api.saveToken(response.text('token'));
    return _admin(response.object('admin'));
  }

  @override
  Future<AdminUser?> restore() async {
    if (!_api.hasToken) return null;
    try {
      final response = await _api.get('/v1/auth/me');
      return _admin(response.object('admin'));
    } on AppFailure {
      return null;
    }
  }

  @override
  Future<void> signOut() async {
    try {
      if (_api.hasToken) await _api.post('/v1/auth/logout');
    } on AppFailure {
      // The token is dropped anyway, and the server expires the session.
    } finally {
      await _api.clearToken();
    }
  }

  static AdminUser _admin(Map<String, dynamic> json) => AdminUser(
    id: json.text('id'),
    name: json.text('name'),
    email: json.text('email'),
    addedAt: DateTime(1970),
  );
}
