import '../../../core/data/mock_backend.dart';
import '../domain/audit_entry.dart';
import '../domain/audit_repository.dart';

class MockAuditRepository implements AuditRepository {
  MockAuditRepository(this._backend);

  final MockBackend _backend;

  @override
  Future<List<AuditEntry>> fetchAll() async {
    await _backend.read();
    return List.of(_backend.audit);
  }
}
