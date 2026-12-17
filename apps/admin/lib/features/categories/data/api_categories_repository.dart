import '../../../core/data/api_client.dart';
import '../../../core/data/app_failure.dart';
import '../../../core/data/json.dart';
import '../domain/categories_repository.dart';
import '../domain/category.dart';

class ApiCategoriesRepository implements CategoriesRepository {
  ApiCategoriesRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<Category>> fetchAll() async {
    final response = await _api.get('/v1/admin/categories');
    return [
      for (final item in response.list('categories'))
        Category(
          id: item.text('id'),
          nameEn: item.text('nameEn'),
          nameAr: item.text('nameAr'),
          active: item.flag('active'),
          jobCount: item.number('jobCount'),
        ),
    ];
  }

  @override
  Future<void> save(Category category) async {
    final body = {
      'nameEn': category.nameEn.trim(),
      'nameAr': category.nameAr.trim(),
      'active': category.active,
    };
    try {
      if (category.id.isEmpty) {
        await _api.post('/v1/admin/categories', body);
      } else {
        await _api.put('/v1/admin/categories/${category.id}', body);
      }
    } on AppFailure catch (error) {
      // The only unique fields are the two names.
      if (error.code == FailureCode.invalidInput) {
        throw const AppFailure(FailureCode.duplicateCategory);
      }
      rethrow;
    }
  }

  @override
  Future<void> delete(String id, {String? reassignTo}) => _api.delete(
    '/v1/admin/categories/$id',
    query: reassignTo == null ? null : {'reassignTo': reassignTo},
  );
}
