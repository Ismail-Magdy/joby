import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:joby_admin/core/data/app_failure.dart';
import 'package:joby_admin/core/storage/key_value_store.dart';
import 'package:joby_admin/features/jobs/domain/logo.dart';

import 'fakes/mock_auth_repository.dart';
import 'fakes/mock_jobs_repository.dart';
import 'support.dart';

Matcher failsWith(FailureCode code) =>
    throwsA(isA<AppFailure>().having((error) => error.code, 'code', code));

void main() {
  test('reading administrator data needs a session', () {
    final repository = MockJobsRepository(testBackend(signedIn: false));
    expect(repository.fetchAll(), failsWith(FailureCode.notAllowed));
  });

  test('a session is restored until sign-out', () async {
    final store = MemoryStore();
    MockAuthRepository repository() =>
        MockAuthRepository(testBackend(signedIn: false), store);

    await repository().signInForDevelopment('admin@joby.test');
    expect((await repository().restore())?.email, 'admin@joby.test');
    await repository().signOut();
    expect(await repository().restore(), isNull);
  });

  test('logos are checked by content', () {
    Uint8List bytes(List<int> head, [int length = 32]) =>
        Uint8List(length)..setRange(0, head.length, head);

    expect(checkLogo(bytes([0x89, 0x50, 0x4E, 0x47, 13, 10, 26, 10])), isNull);
    expect(checkLogo(bytes([0xFF, 0xD8, 0xFF])), isNull);
    expect(
      checkLogo(Uint8List.fromList(utf8.encode('<svg onload="x()"></svg>'))),
      LogoProblem.unsupportedType,
    );
    expect(checkLogo(bytes([])), LogoProblem.unsupportedType);
    expect(
      checkLogo(bytes([0xFF, 0xD8, 0xFF], maxLogoBytes + 1)),
      LogoProblem.tooLarge,
    );
  });
}
