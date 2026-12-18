import 'job.dart';

/// Fields that can block saving or publishing.
enum JobField {
  title,
  company,
  category,
  location,
  description,
  applyUrl,
  expiresAt,
}

/// Today at midnight, for date-only comparisons.
DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

bool isValidApplyUrl(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null) return false;
  if (uri.scheme == 'mailto') return uri.path.contains('@');
  return uri.scheme == 'https' &&
      uri.host.contains('.') &&
      uri.userInfo.isEmpty;
}

/// A draft only needs a title, so work in progress can always be saved.
Set<JobField> draftProblems(Job job) => {
  if (job.titleEn.trim().isEmpty) JobField.title,
  if (job.applyUrl.trim().isNotEmpty && !isValidApplyUrl(job.applyUrl))
    JobField.applyUrl,
};

/// Everything visitors need before a job goes live. The database must enforce
/// the same rules: this check is for guidance, not security.
Set<JobField> publishProblems(Job job, DateTime today) {
  final end = job.expiresAt;
  return {
    ...draftProblems(job),
    if (job.companyName.trim().isEmpty) JobField.company,
    if (job.categoryId == null) JobField.category,
    if (job.descriptionEn.trim().isEmpty) JobField.description,
    if (!isValidApplyUrl(job.applyUrl)) JobField.applyUrl,
    // The closing date is optional; one that is set must not be in the past.
    if (end != null && end.isBefore(today)) JobField.expiresAt,
  };
}

/// Another live or draft job with the same title at the same company.
Job? findDuplicate(Job job, Iterable<Job> others) {
  String key(Job value) =>
      '${value.titleEn.trim().toLowerCase()}|'
      '${value.companyName.trim().toLowerCase()}';
  for (final other in others) {
    if (other.id != job.id &&
        other.status != JobStatus.archived &&
        other.review != ReviewState.pending &&
        key(other) == key(job)) {
      return other;
    }
  }
  return null;
}
