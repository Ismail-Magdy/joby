import 'package:joby_admin/features/authentication/domain/admin_user.dart';
import 'package:joby_admin/features/audit/domain/audit_entry.dart';
import 'package:joby_admin/features/categories/domain/category.dart';
import 'package:joby_admin/features/jobs/domain/job.dart';
import 'fake_config.dart';
import 'package:joby_admin/core/data/app_failure.dart';
import 'mock_seed.dart';

/// An in-memory stand-in for the API, shared by the test repositories.
class MockBackend {
  MockBackend(this.config, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now {
    final empty = config.mockState == 'empty';
    final now = this.clock();
    admins = seedAdmins(now);
    categories = seedCategories();
    jobs = empty ? [] : seedJobs(now);
    audit = empty ? [] : seedAudit(now);
  }

  final FakeConfig config;
  final DateTime Function() clock;

  late List<AdminUser> admins;
  late List<Category> categories;
  late List<Job> jobs;
  late List<AuditEntry> audit;

  /// The signed-in administrator, recorded as the actor of each change.
  AdminUser? session;

  int _sequence = 1000;

  String nextId(String prefix) => '$prefix-${++_sequence}';

  Future<void> latency() => Future<void>.delayed(config.mockDelay);

  /// Every read goes through here. Administrator data needs a session, as row
  /// level security would require.
  Future<void> read() async {
    await latency();
    if (session == null) throw const AppFailure(FailureCode.notAllowed);
    if (config.mockState == 'error') {
      throw const AppFailure(FailureCode.network);
    }
  }

  /// Every write requires a session, as row level security would.
  Future<AdminUser> write() async {
    await latency();
    final actor = session;
    if (actor == null) throw const AppFailure(FailureCode.notAllowed);
    return actor;
  }

  void log(AdminUser actor, AuditAction action, String subject) {
    audit.insert(
      0,
      AuditEntry(
        id: nextId('log'),
        at: clock(),
        actor: actor.name,
        action: action,
        subject: subject,
      ),
    );
  }
}
