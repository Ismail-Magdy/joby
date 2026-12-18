import 'package:joby_admin/features/feedback/domain/feedback_item.dart';
import 'package:joby_admin/features/feedback/domain/feedback_repository.dart';

import 'mock_backend.dart';

class MockFeedbackRepository implements FeedbackRepository {
  MockFeedbackRepository(this._backend);

  final MockBackend _backend;
  final List<FeedbackItem> _items = [
    FeedbackItem(
      id: 'f1',
      kind: FeedbackKind.complaint,
      message: 'The search page is slow on my phone.',
      name: 'Sara',
      contact: 'sara@example.com',
      createdAt: DateTime(2026, 12, 17),
    ),
    FeedbackItem(
      id: 'f2',
      kind: FeedbackKind.suggestion,
      message: 'Please add a filter for remote jobs.',
      status: FeedbackStatus.read,
      createdAt: DateTime(2026, 12, 16),
    ),
  ];

  @override
  Future<List<FeedbackItem>> fetchAll() async {
    await _backend.read();
    return List.of(_items);
  }

  @override
  Future<void> setStatus(String id, FeedbackStatus status) async {
    await _backend.write();
    final index = _items.indexWhere((item) => item.id == id);
    if (index >= 0) _items[index] = _items[index].withStatus(status);
  }

  @override
  Future<void> delete(String id) async {
    await _backend.write();
    _items.removeWhere((item) => item.id == id);
  }
}
