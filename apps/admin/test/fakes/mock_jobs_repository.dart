import 'package:joby_admin/core/data/app_failure.dart';
import 'mock_backend.dart';
import 'package:joby_admin/features/audit/domain/audit_entry.dart';
import 'package:joby_admin/features/jobs/domain/job.dart';
import 'package:joby_admin/features/jobs/domain/job_rules.dart';
import 'package:joby_admin/features/jobs/domain/jobs_repository.dart';
import 'package:joby_admin/features/jobs/domain/pdf_import.dart';
import 'package:joby_admin/features/jobs/domain/reference_data.dart';

class MockJobsRepository implements JobsRepository {
  MockJobsRepository(this._backend);

  final MockBackend _backend;

  @override
  Future<List<Job>> fetchAll() async {
    await _backend.read();
    return List.of(_backend.jobs);
  }

  @override
  Future<Job> fetch(String id) async {
    await _backend.read();
    return _find(id);
  }

  @override
  Future<List<Company>> fetchCompanies() async {
    await _backend.read();
    return const [
      Company('company-1', 'Papyrus Labs (sample)'),
      Company('company-2', 'Nileview Studio (sample)'),
      Company('company-3', 'Lotus Retail (sample)'),
    ];
  }

  Job _find(String id) => _backend.jobs.firstWhere(
    (job) => job.id == id,
    orElse: () => throw const AppFailure(FailureCode.notFound),
  );

  Job _store(Job job) {
    final index = _backend.jobs.indexWhere((other) => other.id == job.id);
    if (index < 0) {
      _backend.jobs.insert(0, job);
    } else {
      _backend.jobs[index] = job;
    }
    return job;
  }

  Job _stamp(Job job) {
    final now = _backend.clock();
    return job.id.isEmpty
        ? job.copyWith(
            id: _backend.nextId('job'),
            createdAt: now,
            updatedAt: now,
          )
        : job.copyWith(updatedAt: now);
  }

  @override
  Future<Job> save(Job job) async {
    final actor = await _backend.write();
    final today = dateOnly(_backend.clock());
    // A live job must stay complete; a draft only needs a title.
    final problems = job.status == JobStatus.published
        ? publishProblems(job, today)
        : draftProblems(job);
    if (problems.isNotEmpty) {
      throw const AppFailure(FailureCode.incompleteJob);
    }
    final created = job.id.isEmpty;
    final saved = _store(_stamp(job));
    _backend.log(
      actor,
      created ? AuditAction.jobCreated : AuditAction.jobUpdated,
      saved.titleEn,
    );
    return saved;
  }

  @override
  Future<Job> publish(Job job) async {
    final actor = await _backend.write();
    if (publishProblems(job, dateOnly(_backend.clock())).isNotEmpty) {
      throw const AppFailure(FailureCode.incompleteJob);
    }
    final saved = _store(
      _stamp(
        job.copyWith(status: JobStatus.published, review: ReviewState.none),
      ),
    );
    _backend.log(actor, AuditAction.jobPublished, saved.titleEn);
    return saved;
  }

  Future<void> _change(
    String id,
    AuditAction action,
    Job Function(Job job) update,
  ) async {
    final actor = await _backend.write();
    final saved = _store(_stamp(update(_find(id))));
    _backend.log(actor, action, saved.titleEn);
  }

  @override
  Future<void> close(String id) => _change(
    id,
    AuditAction.jobClosed,
    (job) => job.copyWith(
      status: JobStatus.expired,
      expiresAt: dateOnly(_backend.clock()),
    ),
  );

  @override
  Future<void> archive(String id) => _change(
    id,
    AuditAction.jobArchived,
    (job) => job.copyWith(status: JobStatus.archived),
  );

  @override
  Future<void> restore(String id) => _change(
    id,
    AuditAction.jobRestored,
    (job) => job.copyWith(status: JobStatus.draft, review: ReviewState.none),
  );

  @override
  Future<Job> duplicate(String id) async {
    final actor = await _backend.write();
    final source = _find(id);
    final copy = _store(
      _stamp(
        source.copyWith(
          id: '',
          titleEn: '${source.titleEn} (copy)',
          status: JobStatus.draft,
          review: ReviewState.none,
          views: 0,
          applyClicks: 0,
        ),
      ),
    );
    _backend.log(actor, AuditAction.jobCreated, copy.titleEn);
    return copy;
  }

  @override
  Future<void> deleteDraft(String id) async {
    final actor = await _backend.write();
    final job = _find(id);
    if (job.status != JobStatus.draft) {
      throw const AppFailure(FailureCode.notAllowed);
    }
    _backend.jobs.removeWhere((other) => other.id == id);
    _backend.log(actor, AuditAction.jobDeleted, job.titleEn);
  }

  @override
  Future<void> reject(String id, String reason) => _change(
    id,
    AuditAction.jobRejected,
    (job) => job.copyWith(
      status: JobStatus.archived,
      review: ReviewState.rejected,
      rejectionReason: reason,
    ),
  );

  @override
  Future<void> reopen(String id) => _change(
    id,
    AuditAction.jobReopened,
    (job) => job.copyWith(
      status: JobStatus.draft,
      review: ReviewState.pending,
      rejectionReason: '',
    ),
  );

  @override
  Future<void> deleteRejected(String id) async {
    final actor = await _backend.write();
    final job = _find(id);
    if (job.review != ReviewState.rejected) {
      throw const AppFailure(FailureCode.notAllowed);
    }
    _backend.jobs.removeWhere((other) => other.id == id);
    _backend.log(actor, AuditAction.jobDeleted, job.titleEn);
  }

  @override
  Future<void> setVisibility(String id, JobVisibility visibility) => _change(
    id,
    visibility == JobVisibility.locked
        ? AuditAction.jobLocked
        : AuditAction.jobUnlocked,
    (job) => job.copyWith(visibility: visibility),
  );

  @override
  Future<void> acceptAsDraft(String id) => _change(
    id,
    AuditAction.jobUpdated,
    (job) => job.copyWith(status: JobStatus.draft, review: ReviewState.none),
  );

  @override
  Future<void> undoArchive(Job original) async {
    final actor = await _backend.write();
    _store(original);
    _backend.log(actor, AuditAction.jobRestored, original.titleEn);
  }

  /// Imports [importedTitles] in order, as the server would after reading the
  /// PDF. The default is two jobs.
  List<String> importedTitles = ['Imported First', 'Imported Second'];

  @override
  Future<PdfImportResult> importPdf(PickedPdf pdf) async {
    final actor = await _backend.write();
    final template = _backend.jobs.firstWhere((job) => job.id == 'job-20');
    // New items go on top, so the first title is stored last: the list then
    // shows the file's order, as the server's newest-first list does.
    for (var number = importedTitles.length; number >= 1; number--) {
      final title = importedTitles[number - 1];
      _store(
        template.copyWith(
          id: 'imported-$number',
          titleEn: title,
        ),
      );
    }
    _backend.log(actor, AuditAction.pdfImported, pdf.name);
    return PdfImportResult(
      found: importedTitles.length,
      created: importedTitles.length,
      duplicates: 0,
      refused: 0,
      leftOut: 0,
    );
  }
}
