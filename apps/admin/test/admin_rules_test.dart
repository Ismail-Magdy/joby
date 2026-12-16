import 'package:flutter_test/flutter_test.dart';
import 'package:joby_admin/core/data/app_failure.dart';
import 'package:joby_admin/features/admins/data/mock_admins_repository.dart';
import 'package:joby_admin/features/categories/data/mock_categories_repository.dart';
import 'package:joby_admin/features/categories/domain/category.dart';

import 'support.dart';

Matcher failsWith(FailureCode code) =>
    throwsA(isA<AppFailure>().having((error) => error.code, 'code', code));

void main() {
  test('the last active administrator cannot be removed', () async {
    final repository = MockAdminsRepository(testBackend());
    // An invitation that was not accepted does not count.
    await repository.invite(name: 'New', email: 'new@joby.test');
    await repository.remove('admin-2');
    expect(repository.remove('admin-1'), failsWith(FailureCode.lastAdmin));
  });

  test('an email can only be invited once', () {
    final repository = MockAdminsRepository(testBackend());
    expect(
      repository.invite(name: 'Again', email: 'ADMIN@joby.test'),
      failsWith(FailureCode.duplicateEmail),
    );
  });

  test('a used category needs a destination for its jobs', () async {
    final backend = testBackend();
    final repository = MockCategoriesRepository(backend);
    await expectLater(
      repository.delete('software'),
      failsWith(FailureCode.categoryInUse),
    );
    await repository.delete('software', reassignTo: 'engineering');
    expect(backend.jobs.where((job) => job.categoryId == 'software'), isEmpty);
  });

  test('a category can be added and then deleted', () async {
    final repository = MockCategoriesRepository(testBackend());
    await repository.save(
      const Category(id: '', nameEn: 'Hospitality', nameAr: 'الضيافة'),
    );
    final added = (await repository.fetchAll()).last;
    expect(added.nameEn, 'Hospitality');
    await repository.delete(added.id);
    expect(
      (await repository.fetchAll()).map((c) => c.id),
      isNot(contains(added.id)),
    );
  });
}
