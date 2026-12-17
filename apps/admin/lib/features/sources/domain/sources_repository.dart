import 'job_source.dart';

abstract interface class SourcesRepository {
  Future<List<JobSourceFeed>> fetchAll();

  /// An empty id creates a source.
  Future<void> save(JobSourceFeed source);

  Future<void> delete(String id);
}
