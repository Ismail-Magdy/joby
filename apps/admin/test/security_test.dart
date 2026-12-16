import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:joby_admin/core/config/app_config.dart';
import 'package:joby_admin/core/data/app_failure.dart';
import 'package:joby_admin/core/data/mock_backend.dart';
import 'package:joby_admin/core/storage/key_value_store.dart';
import 'package:joby_admin/features/authentication/data/mock_auth_repository.dart';
import 'package:joby_admin/features/jobs/data/mock_jobs_repository.dart';
import 'package:joby_admin/features/jobs/domain/logo.dart';

import 'support.dart';

Matcher failsWith(FailureCode code) =>
    throwsA(isA<AppFailure>().having((error) => error.code, 'code', code));

String token(String role) {
  String part(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${part({'alg': 'HS256'})}.${part({'role': role})}.signature';
}

void main() {
  const email = 'admin@joby.test';
  const password = 'password123';

  test('reading administrator data needs a session', () {
    final repository = MockJobsRepository(testBackend(signedIn: false));
    expect(repository.fetchAll(), failsWith(FailureCode.notAllowed));
  });

  test('a secret key is recognised', () {
    AppConfig config(String key) =>
        AppConfig(supabaseUrl: 'https://x', supabaseAnonKey: key);
    expect(config(token('service_role')).hasSecretKey, isTrue);
    expect(config('sb_secret_abc').hasSecretKey, isTrue);
    expect(config(token('anon')).hasSecretKey, isFalse);
    expect(config('sb_publishable_abc').hasSecretKey, isFalse);
    expect(config('not.a.token').hasSecretKey, isFalse);
  });

  test('a release build without demo access refuses to sign in', () {
    const locked = AppConfig(
      supabaseUrl: '',
      supabaseAnonKey: '',
      mockDelay: Duration.zero,
      demoEnabled: false,
    );
    final repository = MockAuthRepository(MockBackend(locked), MemoryStore());
    expect(
      repository.signIn(email, password),
      failsWith(FailureCode.demoDisabled),
    );
  });

  test('repeated failures lock sign-in for a while', () async {
    var now = testNow;
    final backend = testBackend(signedIn: false, clock: () => now);
    final repository = MockAuthRepository(backend, MemoryStore());
    for (var i = 0; i < MockAuthRepository.maxAttempts; i++) {
      await expectLater(
        repository.signIn(email, 'short'),
        failsWith(FailureCode.invalidCredentials),
      );
    }
    await expectLater(
      repository.signIn(email, password),
      failsWith(FailureCode.tooManyAttempts),
    );
    now = now.add(MockAuthRepository.lockout);
    expect((await repository.signIn(email, password)).email, email);
  });

  test('a session is restored until it expires or is signed out', () async {
    var now = testNow;
    final store = MemoryStore();
    MockAuthRepository repository() => MockAuthRepository(
      testBackend(signedIn: false, clock: () => now),
      store,
    );

    await repository().signIn(email, password);
    expect((await repository().restore())?.email, email);

    now = now.add(MockAuthRepository.sessionLifetime);
    expect(await repository().restore(), isNull);
    expect(store.values, isEmpty);

    await repository().signIn(email, password);
    await repository().signOut();
    expect(await repository().restore(), isNull);
  });

  test('a stored session for an unknown administrator is dropped', () async {
    final store = MemoryStore()
      ..values[MockAuthRepository.storageKey] =
          'admin-999|${testNow.add(const Duration(hours: 1)).millisecondsSinceEpoch}';
    final repository = MockAuthRepository(testBackend(signedIn: false), store);
    expect(await repository.restore(), isNull);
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
