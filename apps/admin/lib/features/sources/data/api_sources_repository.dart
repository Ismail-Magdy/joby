import '../../../core/data/api_client.dart';
import '../../../core/data/json.dart';
import '../domain/job_source.dart';
import '../domain/sources_repository.dart';

class ApiSourcesRepository implements SourcesRepository {
  ApiSourcesRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<JobSourceFeed>> fetchAll() async {
    final response = await _api.get('/v1/admin/sources');
    return [
      for (final item in response.list('sources'))
        JobSourceFeed(
          id: item.text('id'),
          name: item.text('name'),
          kind: byName(SourceKind.values, item['kind'], SourceKind.rss),
          url: item.text('url'),
          companyName: item.text('companyName'),
          termsNote: item.text('termsNote'),
          active: item.flag('active'),
          lastRunAt: item['lastRunAt'] == null ? null : item.time('lastRunAt'),
          lastResult: item.text('lastResult'),
        ),
    ];
  }

  @override
  Future<void> save(JobSourceFeed source) async {
    final body = {
      'name': source.name,
      'kind': source.kind.name,
      'url': source.url,
      'companyName': source.companyName,
      'termsNote': source.termsNote,
      'active': source.active,
    };
    if (source.id.isEmpty) {
      await _api.post('/v1/admin/sources', body);
    } else {
      await _api.put('/v1/admin/sources/${source.id}', body);
    }
  }

  @override
  Future<void> delete(String id) => _api.delete('/v1/admin/sources/$id');
}
