/// Why an operation was refused. Each code has a localized message.
enum FailureCode {
  network,
  server,
  invalidInput,
  notAllowed,
  notAnAdmin,
  sessionExpired,
  lastAdmin,
  duplicateEmail,
  duplicateCategory,
  categoryInUse,
  incompleteJob,
  notFound,
  tooManyAttempts,
}

class AppFailure implements Exception {
  const AppFailure(this.code);

  final FailureCode code;

  @override
  String toString() => 'AppFailure(${code.name})';
}
