import 'analytics_report.dart';

abstract interface class AnalyticsRepository {
  /// The last [days] days, ending today.
  Future<AnalyticsReport> fetch({required int days});

  /// A chosen period, both ends included, at most a year.
  Future<AnalyticsReport> fetchRange(DateTime from, DateTime to);
}
