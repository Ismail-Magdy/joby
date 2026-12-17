import 'package:joby_admin/features/sources/domain/job_source.dart';
import 'package:joby_admin/features/sources/domain/sources_repository.dart';

import 'mock_backend.dart';

class MockSourcesRepository implements SourcesRepository {
  MockSourcesRepository(this._backend);

  final MockBackend _backend;
  final List<JobSourceFeed> _sources = [];

  @override
  Future<List<JobSourceFeed>> fetchAll() async {
    await _backend.read();
    return List.of(_sources);
  }

  @override
  Future<void> save(JobSourceFeed source) async {
    await _backend.write();
    _sources
      ..removeWhere((other) => other.id == source.id)
      ..add(source);
  }

  @override
  Future<void> delete(String id) async {
    await _backend.write();
    _sources.removeWhere((other) => other.id == id);
  }
}
