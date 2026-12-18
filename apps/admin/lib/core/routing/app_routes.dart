abstract final class AppRoutes {
  static const String signIn = '/';
  static const String overview = '/overview';
  static const String jobs = '/jobs';
  static const String newJob = '/jobs/new';
  static const String review = '/review';
  static const String categories = '/categories';
  static const String admins = '/admins';
  static const String analytics = '/analytics';
  static const String audit = '/audit';
  static const String sources = '/sources';
  static const String feedback = '/feedback';

  static const String editPrefix = '/jobs/edit/';

  static String editJob(String id) => '$editPrefix$id';
}
