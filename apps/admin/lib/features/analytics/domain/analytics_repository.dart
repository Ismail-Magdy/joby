import 'analytics_report.dart';

abstract interface class AnalyticsRepository {
  Future<AnalyticsReport> fetch({required int days});
}
