import 'audit_entry.dart';

/// Read only: the database writes the log.
abstract interface class AuditRepository {
  Future<List<AuditEntry>> fetchAll();
}
