import 'package:flutter_test/flutter_test.dart';
import 'package:joby_admin/core/data/app_failure.dart';
import 'package:joby_admin/features/jobs/data/mock_jobs_repository.dart';
import 'package:joby_admin/features/jobs/domain/job.dart';
import 'package:joby_admin/features/jobs/domain/job_query.dart';
import 'package:joby_admin/features/jobs/domain/job_rules.dart';

import 'support.dart';

Matcher failsWith(FailureCode code) =>
    throwsA(isA<AppFailure>().having((error) => error.code, 'code', code));

void main() {
  final today = dateOnly(testNow);
  final empty = Job(id: '', createdAt: testNow, updatedAt: testNow);

  test('a draft needs only a title', () {
    expect(draftProblems(empty), {JobField.title});
    expect(draftProblems(empty.copyWith(titleEn: 'Designer')), isEmpty);
  });

  test('publishing needs everything visitors see', () {
    expect(publishProblems(empty, today), containsAll(JobField.values));
  });

  test('only https and mailto application links are accepted', () {
    expect(isValidApplyUrl('https://example.com/a'), isTrue);
    expect(isValidApplyUrl('mailto:jobs@example.com'), isTrue);
    expect(isValidApplyUrl('http://example.com'), isFalse);
    expect(isValidApplyUrl('javascript:alert(1)'), isFalse);
  });

  test('the list hides archived jobs and the review queue', () {
    final jobs = testBackend().jobs;
    final page = queryJobs(jobs, const JobQuery(), today);
    expect(page.total, 13);
    expect(page.pageCount, 2);
    expect(page.items.every((job) => job.review == ReviewState.none), isTrue);
  });

  test('a job past its closing date counts as expired', () {
    final jobs = testBackend().jobs;
    final page = queryJobs(
      jobs,
      const JobQuery().withStatus(JobStatus.expired),
      today,
    );
    expect(page.items.map((job) => job.titleEn), ['Sales Representative']);
  });

  test('a signed-out caller cannot change anything', () {
    final repository = MockJobsRepository(testBackend(signedIn: false));
    expect(repository.archive('job-1'), failsWith(FailureCode.notAllowed));
  });

  test('an incomplete suggestion cannot be published', () async {
    final repository = MockJobsRepository(testBackend());
    final incomplete = await repository.fetch('job-22');
    expect(
      repository.publish(incomplete),
      failsWith(FailureCode.incompleteJob),
    );
  });

  test('publishing a suggestion takes it out of the queue', () async {
    final repository = MockJobsRepository(testBackend());
    final published = await repository.publish(
      await repository.fetch('job-20'),
    );
    expect(published.status, JobStatus.published);
    expect(published.review, ReviewState.none);
  });

  test('a published job cannot be deleted', () {
    final repository = MockJobsRepository(testBackend());
    expect(repository.deleteDraft('job-1'), failsWith(FailureCode.notAllowed));
  });
}
