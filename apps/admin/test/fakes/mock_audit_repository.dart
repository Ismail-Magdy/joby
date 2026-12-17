import 'mock_backend.dart';
import 'package:joby_admin/features/audit/domain/audit_entry.dart';
import 'package:joby_admin/features/audit/domain/audit_repository.dart';

class MockAuditRepository implements AuditRepository {
  MockAuditRepository(this._backend);

  final MockBackend _backend;

  @override
  Future<List<AuditEntry>> fetchAll() async {
    await _backend.read();
    return List.of(_backend.audit);
  }
}
