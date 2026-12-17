import '../../../core/data/api_client.dart';
import '../../../core/data/app_failure.dart';
import '../../../core/data/json.dart';
import '../../authentication/domain/admin_user.dart';
import '../domain/admins_repository.dart';

class ApiAdminsRepository implements AdminsRepository {
  ApiAdminsRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<AdminUser>> fetchAll() async {
    final response = await _api.get('/v1/admin/admins');
    return [
      for (final item in response.list('admins'))
        AdminUser(
          id: item.text('id'),
          name: item.text('name'),
          email: item.text('email'),
          addedAt: item.time('addedAt'),
          invited: item.flag('invited'),
        ),
    ];
  }

  @override
  Future<void> invite({required String name, required String email}) async {
    try {
      await _api.post('/v1/admin/admins', {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
      });
    } on AppFailure catch (error) {
      // The form already checks the shape, so this is a repeated address.
      if (error.code == FailureCode.invalidInput) {
        throw const AppFailure(FailureCode.duplicateEmail);
      }
      rethrow;
    }
  }

  @override
  Future<void> remove(String id) => _api.delete('/v1/admin/admins/$id');
}
