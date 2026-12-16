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

class AnalyticsReport extends Equatable {
  const AnalyticsReport({
    required this.totals,
    required this.viewsByDay,
    required this.topJobs,
  });

  final Map<AnalyticsEvent, int> totals;
  final List<DailyCount> viewsByDay;
  final List<TopJob> topJobs;

  bool get isEmpty => totals.values.every((count) => count == 0);

  @override
  List<Object?> get props => [totals, viewsByDay, topJobs];
}
