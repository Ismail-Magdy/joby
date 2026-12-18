import 'feedback_item.dart';

abstract interface class FeedbackRepository {
  /// Newest first.
  Future<List<FeedbackItem>> fetchAll();

  Future<void> setStatus(String id, FeedbackStatus status);

  Future<void> delete(String id);
}
