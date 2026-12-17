import '../../../core/data/api_client.dart';
import '../../../core/data/json.dart';
import '../domain/audit_entry.dart';
import '../domain/audit_repository.dart';

class ApiAuditRepository implements AuditRepository {
  ApiAuditRepository(this._api);

  final ApiClient _api;

  /// The latest 200 entries.
  @override
  Future<List<AuditEntry>> fetchAll() async {
    final response = await _api.get(
      '/v1/admin/audit',
      query: {'limit': '200'},
    );
    return [
      for (final item in response.list('entries'))
        AuditEntry(
          id: '${item.number('id')}',
          at: item.time('at'),
          actor: item.text('actor'),
          action: byName(
            AuditAction.values,
            item['action'],
            AuditAction.jobUpdated,
          ),
          subject: item.text('subject'),
        ),
    ];
  }
}
