import '../../authentication/domain/admin_user.dart';

/// Accounts are created on the server, never from the browser.
abstract interface class AdminsRepository {
  Future<List<AdminUser>> fetchAll();

  Future<void> invite({required String name, required String email});

  /// The last active administrator cannot be removed.
  Future<void> remove(String id);
}
