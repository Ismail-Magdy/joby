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

  /// The PDF import is not set up on the server.
  importUnavailable,

  /// The AI service has no free quota left for now.
  aiQuota,

  /// The AI service could not read the PDF.
  aiFailed,
}

class AppFailure implements Exception {
  const AppFailure(this.code, [this.detail]);

  final FailureCode code;

  /// A short hint from the server, for the administrator. Never a secret.
  final String? detail;

  @override
  String toString() => 'AppFailure(${code.name})';
}
