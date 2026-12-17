import 'package:equatable/equatable.dart';

/// The product events. There is deliberately no listing-impression event.
enum AnalyticsEvent { jobCardClick, jobDetailsView, lockedJobClick, applyNowClick }

class DailyCount extends Equatable {
  const DailyCount(this.day, this.count);

  final DateTime day;
  final int count;

  @override
  List<Object?> get props => [day, count];
}

class TopJob extends Equatable {
  const TopJob({
    required this.jobId,
    required this.title,
    required this.views,
    required this.applyClicks,
  });

  final String jobId;
  final String title;
  final int views;
  final int applyClicks;

  @override
  List<Object?> get props => [jobId, title, views, applyClicks];
}

/// How many jobs there are now, whatever the chosen period.
class JobCounts extends Equatable {
  const JobCounts({
    this.total = 0,
    this.published = 0,
    this.locked = 0,
    this.expired = 0,
  });

  final int total;
  final int published;

  /// Published jobs whose details are locked.
  final int locked;
  final int expired;

  @override
  List<Object?> get props => [total, published, locked, expired];
}

class AnalyticsReport extends Equatable {
  const AnalyticsReport({
    this.jobs = const JobCounts(),
    required this.totals,
    required this.viewsByDay,
    required this.topJobs,
  });

  final JobCounts jobs;
  final Map<AnalyticsEvent, int> totals;
  final List<DailyCount> viewsByDay;
  final List<TopJob> topJobs;

  bool get isEmpty => totals.values.every((count) => count == 0);

  @override
  List<Object?> get props => [jobs, totals, viewsByDay, topJobs];
}
