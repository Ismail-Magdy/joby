import 'package:flutter_test/flutter_test.dart';
import 'package:joby_admin/core/data/app_failure.dart';
import 'fakes/mock_jobs_repository.dart';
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
    // The location is the one optional field.
    // The location and the closing date are optional.
    expect(
      publishProblems(empty, today),
      JobField.values.toSet().difference({
        JobField.location,
        JobField.expiresAt,
      }),
    );
  });

  test('a closing date, when set, cannot be in the past', () {
    final complete = Job(
      id: '',
      createdAt: testNow,
      updatedAt: testNow,
      titleEn: 'Designer',
      companyName: 'Nileview',
      categoryId: 'design',
      descriptionEn: 'Role',
      applyUrl: 'https://example.com/apply',
    );
    expect(publishProblems(complete, today), isEmpty);
    expect(
      publishProblems(
        complete.copyWith(expiresAt: today.subtract(const Duration(days: 1))),
        today,
      ),
      {JobField.expiresAt},
    );
    expect(
      publishProblems(
        complete.copyWith(expiresAt: today.add(const Duration(days: 3))),
        today,
      ),
      isEmpty,
    );
  });

  test('a job without a closing date can be published and never expires', () async {
    final repository = MockJobsRepository(testBackend());
    final published = await repository.publish(
      Job(
        id: '',
        createdAt: testNow,
        updatedAt: testNow,
        titleEn: 'Open ended',
        companyName: 'Nileview',
        categoryId: 'design',
        descriptionEn: 'Role',
        applyUrl: 'https://example.com/apply',
      ),
    );
    expect(published.status, JobStatus.published);
    expect(published.expiresAt, isNull);
    expect(
      published.statusOn(today.add(const Duration(days: 4000))),
      JobStatus.published,
    );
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

  test('a rejected suggestion can go back to the queue', () async {
    final repository = MockJobsRepository(testBackend());
    await repository.reject('job-20', 'Duplicate');
    expect((await repository.fetch('job-20')).review, ReviewState.rejected);
    await repository.reopen('job-20');
    final reopened = await repository.fetch('job-20');
    expect(reopened.review, ReviewState.pending);
    expect(reopened.rejectionReason, isEmpty);
  });

  test('only a rejected item can be deleted as rejected', () async {
    final repository = MockJobsRepository(testBackend());
    await expectLater(
      repository.deleteRejected('job-1'),
      failsWith(FailureCode.notAllowed),
    );
    await repository.deleteRejected('job-23');
    expect(repository.fetch('job-23'), failsWith(FailureCode.notFound));
  });

  test('locking changes visibility only', () async {
    final repository = MockJobsRepository(testBackend());
    await repository.setVisibility('job-1', JobVisibility.locked);
    final job = await repository.fetch('job-1');
    expect(job.visibility, JobVisibility.locked);
    expect(job.status, JobStatus.published);
  });

  test('a published job cannot be deleted', () {
    final repository = MockJobsRepository(testBackend());
    expect(repository.deleteDraft('job-1'), failsWith(FailureCode.notAllowed));
  });
}
