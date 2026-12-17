import 'package:joby_admin/core/data/app_failure.dart';
import 'mock_backend.dart';
import 'package:joby_admin/features/audit/domain/audit_entry.dart';
import 'package:joby_admin/features/authentication/domain/admin_user.dart';
import 'package:joby_admin/features/admins/domain/admins_repository.dart';

class MockAdminsRepository implements AdminsRepository {
  MockAdminsRepository(this._backend);

  final MockBackend _backend;

  @override
  Future<List<AdminUser>> fetchAll() async {
    await _backend.read();
    return List.of(_backend.admins);
  }

  @override
  Future<void> invite({required String name, required String email}) async {
    final actor = await _backend.write();
    final wanted = email.trim().toLowerCase();
    if (_backend.admins.any((a) => a.email.toLowerCase() == wanted)) {
      throw const AppFailure(FailureCode.duplicateEmail);
    }
    _backend.admins.add(
      AdminUser(
        id: _backend.nextId('admin'),
        name: name.trim(),
        email: wanted,
        addedAt: _backend.clock(),
        invited: true,
      ),
    );
    _backend.log(actor, AuditAction.adminInvited, wanted);
  }

  @override
  Future<void> remove(String id) async {
    final actor = await _backend.write();
    final target = _backend.admins.firstWhere(
      (a) => a.id == id,
      orElse: () => throw const AppFailure(FailureCode.notFound),
    );
    // Invited accounts cannot sign in yet, so they do not count.
    final others = _backend.admins.where((a) => a.id != id && !a.invited);
    if (!target.invited && others.isEmpty) {
      throw const AppFailure(FailureCode.lastAdmin);
    }
    _backend.admins.removeWhere((a) => a.id == id);
    if (_backend.session?.id == id) _backend.session = null;
    _backend.log(actor, AuditAction.adminRemoved, target.email);
  }
}
