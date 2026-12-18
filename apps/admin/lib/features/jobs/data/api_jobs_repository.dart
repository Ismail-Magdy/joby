import 'dart:convert';

import '../../../core/data/api_client.dart';
import '../../../core/data/app_failure.dart';
import '../../../core/data/json.dart';
import '../domain/job.dart';
import '../domain/jobs_repository.dart';
import '../domain/pdf_import.dart';
import '../domain/reference_data.dart';

/// Jobs and the collector's suggestions, over the API.
///
/// A suggestion is a [Job] whose [Job.review] is not [ReviewState.none]; its id
/// belongs to the suggestions, not to the jobs.
class ApiJobsRepository implements JobsRepository {
  ApiJobsRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<Job>> fetchAll() async {
    final responses = await Future.wait([
      _api.get('/v1/admin/jobs'),
      _api.get('/v1/admin/candidates'),
    ]);
    return [
      for (final item in responses[0].list('jobs')) jobFromJson(item),
      for (final item in responses[1].list('candidates'))
        candidateFromJson(item),
    ];
  }

  @override
  Future<Job> fetch(String id) async {
    for (final job in await fetchAll()) {
      if (job.id == id) return job;
    }
    throw const AppFailure(FailureCode.notFound);
  }

  @override
  Future<List<Company>> fetchCompanies() async {
    final response = await _api.get('/v1/admin/companies');
    return [
      for (final item in response.list('companies'))
        Company(
          item.text('id'),
          item.text('name'),
          logoKey: item.optionalText('logoKey'),
        ),
    ];
  }

  @override
  Future<Job> save(Job job) => _write(job, publish: false);

  @override
  Future<Job> publish(Job job) => _write(job, publish: true);

  Future<Job> _write(Job job, {required bool publish}) async {
    final body = {'job': await _input(job), 'publish': publish};
    if (job.review == ReviewState.pending) {
      final response = await _api.post(
        '/v1/admin/candidates/${job.id}/approve',
        body,
      );
      return _job(response.text('jobId'));
    }
    final response = job.id.isEmpty
        ? await _api.post('/v1/admin/jobs', body)
        : await _api.put('/v1/admin/jobs/${job.id}', body);
    return jobFromJson(response.object('job'));
  }

  Future<Job> _job(String id) async =>
      jobFromJson((await _api.get('/v1/admin/jobs/$id')).object('job'));

  Future<Map<String, Object?>> _input(Job job) async {
    String? uploaded;
    final bytes = job.companyLogo;
    if (bytes != null) {
      uploaded = (await _api.upload('/v1/admin/logos', bytes)).text('key');
    }
    final end = job.expiresAt;
    return {
      'titleEn': job.titleEn,
      'titleAr': job.titleAr,
      'companyName': job.companyName,
      'categoryId': job.categoryId,
      'locationId': job.locationId,
      'jobType': job.type.name,
      'workMode': job.mode.name,
      'level': job.level.name,
      'descriptionEn': job.descriptionEn,
      'descriptionAr': job.descriptionAr,
      'requirementsEn': job.requirementsEn,
      'requirementsAr': job.requirementsAr,
      'salaryText': job.salaryText,
      'applyUrl': job.applyUrl,
      'sourceUrl': job.sourceUrl,
      'expiresOn': end == null ? null : isoDay(end),
      'visibility': job.visibility.name,
      // Leaving the key out keeps the company's current logo.
      if (uploaded != null)
        'companyLogoKey': uploaded
      else if (job.logoRemoved)
        'companyLogoKey': null,
    };
  }

  Future<void> _action(String id, String action) =>
      _api.post('/v1/admin/jobs/$id/actions', {'action': action});

  @override
  Future<void> close(String id) => _action(id, 'close');

  @override
  Future<void> archive(String id) => _action(id, 'archive');

  @override
  Future<void> restore(String id) => _action(id, 'restore');

  @override
  Future<void> undoArchive(Job original) async {
    await restore(original.id);
    // A restored job is a draft; a live one goes live again.
    if (original.status == JobStatus.published) {
      await _action(original.id, 'publish');
    }
  }

  @override
  Future<Job> duplicate(String id) async {
    final response = await _api.post('/v1/admin/jobs/$id/actions', {
      'action': 'duplicate',
    });
    return jobFromJson(response.object('job'));
  }

  @override
  Future<void> deleteDraft(String id) => _api.delete('/v1/admin/jobs/$id');

  @override
  Future<void> setVisibility(String id, JobVisibility visibility) => _action(
    id,
    visibility == JobVisibility.locked ? 'lock' : 'unlock',
  );

  @override
  Future<void> reject(String id, String reason) =>
      _api.post('/v1/admin/candidates/$id/reject', {'reason': reason});

  @override
  Future<void> reopen(String id) =>
      _api.post('/v1/admin/candidates/$id/reopen');

  @override
  Future<void> deleteRejected(String id) =>
      _api.delete('/v1/admin/candidates/$id');

  @override
  Future<void> acceptAsDraft(String id) async {
    await save(await fetch(id));
  }

  @override
  Future<PdfImportResult> importPdf(PickedPdf pdf) async {
    // A PDF travels as base64 text; a text file as the text itself.
    final text = isTextFile(pdf.name);
    final response = await _api.uploadText(
      text ? '/v1/admin/imports/text' : '/v1/admin/imports/pdf',
      text ? utf8.decode(pdf.bytes) : base64Encode(pdf.bytes),
      query: {'name': pdf.name},
    );
    return PdfImportResult(
      found: response.number('found'),
      created: response.number('created'),
      duplicates: response.number('duplicates'),
      refused: response.number('refused'),
      leftOut: response.number('leftOut'),
    );
  }
}

Job _content(
  Map<String, dynamic> json, {
  required JobStatus status,
  required JobVisibility visibility,
  required JobSource source,
  required ReviewState review,
}) => Job(
  id: json.text('id'),
  titleEn: json.text('titleEn'),
  titleAr: json.text('titleAr'),
  companyName: json.text('companyName'),
  companyLogoKey: json.optionalText('companyLogoKey'),
  categoryId: json.optionalText('categoryId'),
  locationId: json.optionalText('locationId'),
  type: byName(JobType.values, json['jobType'], JobType.fullTime),
  mode: byName(WorkMode.values, json['workMode'], WorkMode.onSite),
  level: byName(ExperienceLevel.values, json['level'], ExperienceLevel.mid),
  descriptionEn: json.text('descriptionEn'),
  descriptionAr: json.text('descriptionAr'),
  requirementsEn: json.text('requirementsEn'),
  requirementsAr: json.text('requirementsAr'),
  salaryText: json.text('salaryText'),
  applyUrl: json.text('applyUrl'),
  expiresAt: parseDay(json.optionalText('expiresOn')),
  status: status,
  visibility: visibility,
  source: source,
  sourceUrl: json.text('sourceUrl'),
  review: review,
  rejectionReason: json.text('rejectionReason'),
  views: json.number('views'),
  applyClicks: json.number('applyClicks'),
  createdAt: json.time('createdAt'),
  updatedAt: json.time('updatedAt'),
);

Job jobFromJson(Map<String, dynamic> json) => _content(
  json,
  status: byName(JobStatus.values, json['status'], JobStatus.draft),
  visibility: byName(
    JobVisibility.values,
    json['visibility'],
    JobVisibility.public,
  ),
  source: byName(JobSource.values, json['source'], JobSource.manual),
  review: ReviewState.none,
);

Job candidateFromJson(Map<String, dynamic> json) {
  final rejected = json['status'] == 'rejected';
  return _content(
    json,
    status: rejected ? JobStatus.archived : JobStatus.draft,
    visibility: JobVisibility.public,
    source: JobSource.automation,
    review: rejected ? ReviewState.rejected : ReviewState.pending,
  );
}
