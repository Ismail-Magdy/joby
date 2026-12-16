/// Why the backend refused an operation. Each code has a localized message.
enum FailureCode {
  network,
  invalidCredentials,
  notAllowed,
  lastAdmin,
  duplicateEmail,
  duplicateCategory,
  categoryInUse,
  incompleteJob,
  notFound,
  tooManyAttempts,
  demoDisabled,
}

class AppFailure implements Exception {
  const AppFailure(this.code);

  final FailureCode code;

  @override
  String toString() => 'AppFailure(${code.name})';
}
