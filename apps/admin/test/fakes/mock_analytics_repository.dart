import 'mock_backend.dart';
import 'package:joby_admin/features/jobs/domain/job_rules.dart';
import 'package:joby_admin/features/analytics/domain/analytics_report.dart';
import 'package:joby_admin/features/analytics/domain/analytics_repository.dart';

/// Deterministic sample numbers.
class MockAnalyticsRepository implements AnalyticsRepository {
  MockAnalyticsRepository(this._backend);

  final MockBackend _backend;

  @override
  Future<AnalyticsReport> fetchRange(DateTime from, DateTime to) =>
      fetch(days: to.difference(from).inDays + 1);

  @override
  Future<AnalyticsReport> fetch({required int days}) async {
    await _backend.read();
    final today = dateOnly(_backend.clock());
    final empty = _backend.jobs.isEmpty;
    final byDay = [
      for (var i = days - 1; i >= 0; i--)
        DailyCount(
          today.subtract(Duration(days: i)),
          empty ? 0 : 40 + (i * 37) % 55,
        ),
    ];
    final views = byDay.fold<int>(0, (sum, day) => sum + day.count);
    final top = _backend.jobs.where((job) => job.views > 0).toList()
      ..sort((a, b) => b.views.compareTo(a.views));
    return AnalyticsReport(
      totals: {
        AnalyticsEvent.jobCardClick: (views * 1.3).round(),
        AnalyticsEvent.jobDetailsView: views,
        AnalyticsEvent.lockedJobClick: (views * 0.18).round(),
        AnalyticsEvent.applyNowClick: (views * 0.14).round(),
      },
      viewsByDay: byDay,
      topJobs: [
        for (final job in top.take(5))
          TopJob(
            jobId: job.id,
            title: job.titleEn,
            views: job.views,
            applyClicks: job.applyClicks,
          ),
      ],
    );
  }
}
