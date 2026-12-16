import 'package:equatable/equatable.dart';

import 'job.dart';

enum JobSort { updated, title, closing, views }

const int jobsPageSize = 10;

/// What the jobs list is showing. Review items live in their own queue.
class JobQuery extends Equatable {
  const JobQuery({
    this.search = '',
    this.status,
    this.categoryId,
    this.visibility,
    this.sort = JobSort.updated,
    this.page = 0,
  });

  final String search;

  /// `null` shows every status except archived.
  final JobStatus? status;
  final String? categoryId;
  final JobVisibility? visibility;
  final JobSort sort;
  final int page;

  bool get isFiltered =>
      search.isNotEmpty || categoryId != null || visibility != null;

  JobQuery withSearch(String value) => _copy(search: value);
  JobQuery withSort(JobSort value) => _copy(sort: value);
  JobQuery withPage(int value) => JobQuery(
    search: search,
    status: status,
    categoryId: categoryId,
    visibility: visibility,
    sort: sort,
    page: value,
  );
  JobQuery withStatus(JobStatus? value) => JobQuery(
    search: search,
    status: value,
    categoryId: categoryId,
    visibility: visibility,
    sort: sort,
  );
  JobQuery withCategory(String? value) => JobQuery(
    search: search,
    status: status,
    categoryId: value,
    visibility: visibility,
    sort: sort,
  );
  JobQuery withVisibility(JobVisibility? value) => JobQuery(
    search: search,
    status: status,
    categoryId: categoryId,
    visibility: value,
    sort: sort,
  );

  /// Changing the search or sort goes back to the first page.
  JobQuery _copy({String? search, JobSort? sort}) => JobQuery(
    search: search ?? this.search,
    status: status,
    categoryId: categoryId,
    visibility: visibility,
    sort: sort ?? this.sort,
  );

  @override
  List<Object?> get props => [
    search,
    status,
    categoryId,
    visibility,
    sort,
    page,
  ];
}

class JobPage extends Equatable {
  const JobPage({
    required this.items,
    required this.total,
    required this.page,
    required this.pageCount,
  });

  final List<Job> items;
  final int total;
  final int page;
  final int pageCount;

  @override
  List<Object?> get props => [items, total, page, pageCount];
}

JobPage queryJobs(List<Job> jobs, JobQuery query, DateTime today) {
  final needle = query.search.trim().toLowerCase();
  final found = jobs.where((job) {
    if (job.review != ReviewState.none) return false;
    final status = job.statusOn(today);
    if (query.status == null) {
      if (status == JobStatus.archived) return false;
    } else if (status != query.status) {
      return false;
    }
    if (query.categoryId != null && job.categoryId != query.categoryId) {
      return false;
    }
    if (query.visibility != null && job.visibility != query.visibility) {
      return false;
    }
    return needle.isEmpty ||
        job.titleEn.toLowerCase().contains(needle) ||
        job.titleAr.contains(needle) ||
        job.companyName.toLowerCase().contains(needle);
  }).toList();

  final far = DateTime(9999);
  found.sort(
    (a, b) => switch (query.sort) {
      JobSort.updated => b.updatedAt.compareTo(a.updatedAt),
      JobSort.title => a.titleEn.toLowerCase().compareTo(
        b.titleEn.toLowerCase(),
      ),
      JobSort.closing => (a.expiresAt ?? far).compareTo(b.expiresAt ?? far),
      JobSort.views => b.views.compareTo(a.views),
    },
  );

  final pageCount = found.isEmpty
      ? 1
      : (found.length + jobsPageSize - 1) ~/ jobsPageSize;
  final page = query.page.clamp(0, pageCount - 1);
  return JobPage(
    items: found.skip(page * jobsPageSize).take(jobsPageSize).toList(),
    total: found.length,
    page: page,
    pageCount: pageCount,
  );
}
