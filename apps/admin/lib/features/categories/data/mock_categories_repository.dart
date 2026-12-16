import '../../../core/data/app_failure.dart';
import '../../../core/data/mock_backend.dart';
import '../../audit/domain/audit_entry.dart';
import '../domain/categories_repository.dart';
import '../domain/category.dart';

class MockCategoriesRepository implements CategoriesRepository {
  MockCategoriesRepository(this._backend);

  final MockBackend _backend;

  int _count(String id) =>
      _backend.jobs.where((job) => job.categoryId == id).length;

  @override
  Future<List<Category>> fetchAll() async {
    await _backend.read();
    return [
      for (final category in _backend.categories)
        Category(
          id: category.id,
          nameEn: category.nameEn,
          nameAr: category.nameAr,
          active: category.active,
          jobCount: _count(category.id),
        ),
    ];
  }

  @override
  Future<void> save(Category category) async {
    final actor = await _backend.write();
    final name = category.nameEn.trim().toLowerCase();
    final taken = _backend.categories.any(
      (other) =>
          other.id != category.id &&
          (other.nameEn.toLowerCase() == name ||
              other.nameAr == category.nameAr.trim()),
    );
    if (taken) throw const AppFailure(FailureCode.duplicateCategory);

    final stored = Category(
      id: category.id.isEmpty ? _backend.nextId('category') : category.id,
      nameEn: category.nameEn.trim(),
      nameAr: category.nameAr.trim(),
      active: category.active,
    );
    final index = _backend.categories.indexWhere((c) => c.id == stored.id);
    if (index < 0) {
      _backend.categories.add(stored);
    } else {
      _backend.categories[index] = stored;
    }
    _backend.log(actor, AuditAction.categorySaved, stored.nameEn);
  }

  @override
  Future<void> delete(String id, {String? reassignTo}) async {
    final actor = await _backend.write();
    final category = _backend.categories.firstWhere(
      (c) => c.id == id,
      orElse: () => throw const AppFailure(FailureCode.notFound),
    );
    if (_count(id) > 0) {
      if (reassignTo == null || reassignTo == id) {
        throw const AppFailure(FailureCode.categoryInUse);
      }
      _backend.jobs = [
        for (final job in _backend.jobs)
          job.categoryId == id ? job.copyWith(categoryId: reassignTo) : job,
      ];
    }
    _backend.categories.removeWhere((c) => c.id == id);
    _backend.log(actor, AuditAction.categoryDeleted, category.nameEn);
  }
}
