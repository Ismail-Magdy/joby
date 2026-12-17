import '../../../core/data/api_client.dart';
import '../../../core/data/json.dart';
import '../domain/analytics_report.dart';
import '../domain/analytics_repository.dart';

class ApiAnalyticsRepository implements AnalyticsRepository {
  ApiAnalyticsRepository(this._api);

  final ApiClient _api;

  static const Map<String, AnalyticsEvent> _events = {
    'job_card_click': AnalyticsEvent.jobCardClick,
    'job_details_view': AnalyticsEvent.jobDetailsView,
    'locked_job_click': AnalyticsEvent.lockedJobClick,
    'apply_now_click': AnalyticsEvent.applyNowClick,
  };

  @override
  Future<AnalyticsReport> fetch({required int days}) {
    final now = DateTime.now();
    return fetchRange(DateTime(now.year, now.month, now.day - days + 1), now);
  }

  @override
  Future<AnalyticsReport> fetchRange(DateTime from, DateTime to) async {
    final response = await _api.get(
      '/v1/admin/analytics',
      query: {'from': isoDay(from), 'to': isoDay(to)},
    );
    return reportFromJson(response);
  }

  static AnalyticsReport reportFromJson(Map<String, dynamic> response) {
    final totals = {for (final event in AnalyticsEvent.values) event: 0};
    final views = <String, int>{};
    for (final row in response.list('daily')) {
      final event = _events[row['event']];
      if (event == null) continue;
      totals[event] = totals[event]! + row.number('count');
      if (event == AnalyticsEvent.jobDetailsView) {
        views[row.text('day')] = row.number('count');
      }
    }

    // The server omits days without events; the chart needs every day.
    final first = parseDay(response.optionalText('from'));
    final last = parseDay(response.optionalText('to'));
    final byDay = <DailyCount>[];
    if (first != null && last != null) {
      for (
        var day = first;
        !day.isAfter(last);
        day = DateTime(day.year, day.month, day.day + 1)
      ) {
        byDay.add(DailyCount(day, views[isoDay(day)] ?? 0));
      }
    }

    final jobs = response.object('jobs');
    return AnalyticsReport(
      jobs: JobCounts(
        total: jobs.number('total'),
        published: jobs.number('published'),
        locked: jobs.number('locked'),
        expired: jobs.number('expired'),
      ),
      totals: totals,
      viewsByDay: byDay,
      topJobs: [
        for (final row in response.list('top'))
          TopJob(
            jobId: row.text('id'),
            title: row.text('titleEn'),
            views: row.number('views'),
            applyClicks: row.number('applyClicks'),
          ),
      ],
    );
  }
}
