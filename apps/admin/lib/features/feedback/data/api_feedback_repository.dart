import '../../../core/data/api_client.dart';
import '../../../core/data/json.dart';
import '../domain/feedback_item.dart';
import '../domain/feedback_repository.dart';

class ApiFeedbackRepository implements FeedbackRepository {
  ApiFeedbackRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<FeedbackItem>> fetchAll() async {
    final response = await _api.get('/v1/admin/feedback');
    return [
      for (final item in response.list('feedback'))
        FeedbackItem(
          id: item.text('id'),
          kind: byName(FeedbackKind.values, item['kind'], FeedbackKind.other),
          message: item.text('message'),
          name: item.text('name'),
          contact: item.text('contact'),
          locale: item.text('locale'),
          status: FeedbackStatus.fromApi(item['status']),
          createdAt: item.time('createdAt'),
        ),
    ];
  }

  @override
  Future<void> setStatus(String id, FeedbackStatus status) =>
      _api.put('/v1/admin/feedback/$id', {'status': status.api});

  @override
  Future<void> delete(String id) => _api.delete('/v1/admin/feedback/$id');
}
