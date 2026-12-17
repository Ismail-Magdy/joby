import 'package:joby_admin/features/authentication/domain/admin_user.dart';
import 'package:joby_admin/features/audit/domain/audit_entry.dart';
import 'package:joby_admin/features/categories/domain/category.dart';
import 'package:joby_admin/features/jobs/domain/job.dart';
import 'package:joby_admin/features/jobs/domain/job_rules.dart';

/// Sample data. Every person and company here is invented.
List<AdminUser> seedAdmins(DateTime now) => [
  AdminUser(
    id: 'admin-1',
    name: 'Demo Admin',
    email: 'admin@joby.test',
    addedAt: now.subtract(const Duration(days: 90)),
  ),
  AdminUser(
    id: 'admin-2',
    name: 'Second Admin',
    email: 'second@joby.test',
    addedAt: now.subtract(const Duration(days: 30)),
  ),
];

/// The category list of the mobile app.
// A copy, because administrators add and remove categories.
List<Category> seedCategories() => List.of(const [
  Category(id: 'software', nameEn: 'Software Engineering', nameAr: 'هندسة البرمجيات'),
  Category(id: 'data-ai', nameEn: 'Data & Artificial Intelligence', nameAr: 'البيانات والذكاء الاصطناعي'),
  Category(id: 'devops', nameEn: 'DevOps, Cloud & Infrastructure', nameAr: 'DevOps والسحابة والبنية التحتية'),
  Category(id: 'security', nameEn: 'Cybersecurity', nameAr: 'الأمن السيبراني'),
  Category(id: 'product', nameEn: 'Product & Project Management', nameAr: 'إدارة المنتجات والمشاريع'),
  Category(id: 'qa', nameEn: 'Quality Assurance & Testing', nameAr: 'ضمان الجودة والاختبار'),
  Category(id: 'design', nameEn: 'Design & Creative', nameAr: 'التصميم والإبداع'),
  Category(id: 'marketing', nameEn: 'Marketing & Content', nameAr: 'التسويق والمحتوى'),
  Category(id: 'sales', nameEn: 'Sales & Customer Success', nameAr: 'المبيعات ونجاح العملاء'),
  Category(id: 'hr', nameEn: 'Human Resources', nameAr: 'الموارد البشرية'),
  Category(id: 'finance', nameEn: 'Finance & Accounting', nameAr: 'المالية والمحاسبة'),
  Category(id: 'engineering', nameEn: 'Engineering', nameAr: 'الهندسة'),
  Category(id: 'architecture', nameEn: 'Architecture & Interior Design', nameAr: 'العمارة والتصميم الداخلي'),
  Category(id: 'healthcare', nameEn: 'Healthcare & Medical', nameAr: 'الرعاية الصحية والطب'),
  Category(id: 'operations', nameEn: 'Operations, Supply Chain & Logistics', nameAr: 'العمليات وسلاسل الإمداد'),
  Category(id: 'education', nameEn: 'Education & Training', nameAr: 'التعليم والتدريب'),
  Category(id: 'legal', nameEn: 'Legal & Consulting', nameAr: 'القانون والاستشارات'),
]);

List<Job> seedJobs(DateTime now) {
  final today = dateOnly(now);
  const description =
      'We are looking for someone to join a small, focused team.\n'
      '## What you will do\n'
      '- Own your work from idea to release\n'
      '- Work closely with product and design\n'
      '## Requirements\n'
      '- Relevant experience or a strong portfolio\n'
      '- Clear written communication';

  Job job(
    int number,
    String titleEn,
    String titleAr,
    String company,
    String category,
    String location, {
    int expiresIn = 30,
    JobStatus status = JobStatus.published,
    JobVisibility visibility = JobVisibility.public,
    JobType type = JobType.fullTime,
    WorkMode mode = WorkMode.hybrid,
    ExperienceLevel level = ExperienceLevel.mid,
    ReviewState review = ReviewState.none,
    String? body,
    String reason = '',
  }) {
    final updated = now.subtract(Duration(hours: number * 5));
    final live = status == JobStatus.published || status == JobStatus.expired;
    return Job(
      id: 'job-$number',
      titleEn: titleEn,
      titleAr: titleAr,
      companyName: company,
      categoryId: category,
      locationId: location,
      type: type,
      mode: mode,
      level: level,
      descriptionEn: body ?? description,
      applyUrl: 'https://example.com/apply/$number',
      expiresAt: today.add(Duration(days: expiresIn)),
      status: status,
      visibility: visibility,
      source: review == ReviewState.pending
          ? JobSource.automation
          : JobSource.manual,
      sourceUrl: review == ReviewState.pending
          ? 'https://example.com/source/$number'
          : '',
      review: review,
      rejectionReason: reason,
      views: live ? 640 - number * 27 : 0,
      applyClicks: live ? 90 - number * 4 : 0,
      createdAt: updated.subtract(const Duration(days: 3)),
      updatedAt: updated,
    );
  }

  return [
    job(1, 'Senior Flutter Developer', 'مطور Flutter أول', 'Papyrus Labs (sample)', 'software', 'cairo', level: ExperienceLevel.senior),
    job(2, 'Product Designer', 'مصمم منتجات', 'Nileview Studio (sample)', 'design', 'giza', mode: WorkMode.remote, expiresIn: 5),
    job(3, 'Data Analyst', 'محلل بيانات', 'Lotus Retail (sample)', 'data-ai', 'cairo', visibility: JobVisibility.locked, expiresIn: 12),
    job(4, 'Backend Engineer', 'مهندس Backend', 'Papyrus Labs (sample)', 'software', 'alexandria', mode: WorkMode.remote),
    job(5, 'Marketing Intern', 'متدرب تسويق', 'Lotus Retail (sample)', 'marketing', 'cairo', type: JobType.internship, expiresIn: 3),
    job(6, 'DevOps Engineer', 'مهندس DevOps', 'Oasis Logistics (sample)', 'devops', 'riyadh', type: JobType.contract, level: ExperienceLevel.senior),
    job(7, 'QA Engineer', 'مهندس ضمان جودة', 'Atlas Learning (sample)', 'qa', 'mansoura'),
    job(8, 'Customer Success Specialist', 'أخصائي نجاح العملاء', 'Atlas Learning (sample)', 'sales', 'cairo', type: JobType.partTime),
    job(9, 'Financial Accountant', 'محاسب مالي', 'Oasis Logistics (sample)', 'finance', 'alexandria'),
    job(10, 'Security Analyst', 'محلل أمن معلومات', 'Cedar Health (sample)', 'security', 'cairo'),
    job(11, 'Project Manager', 'مدير مشروع', 'Nileview Studio (sample)', 'product', 'cairo', level: ExperienceLevel.lead),
    job(12, 'Content Writer', '', 'Nileview Studio (sample)', 'marketing', 'cairo', status: JobStatus.draft, body: ''),
    job(13, 'Sales Representative', 'مندوب مبيعات', 'Lotus Retail (sample)', 'sales', 'cairo', expiresIn: -4),
    job(14, 'Interior Designer', 'مصمم داخلي', 'Nileview Studio (sample)', 'architecture', 'giza', status: JobStatus.archived),
    // The review queue, as the nightly automation would fill it.
    job(20, 'Mobile QA Intern', 'متدرب اختبار تطبيقات', 'Cedar Health (sample)', 'qa', 'cairo', status: JobStatus.draft, review: ReviewState.pending, type: JobType.internship, level: ExperienceLevel.junior),
    job(21, 'Data Analyst', 'محلل بيانات', 'Lotus Retail (sample)', 'data-ai', 'cairo', status: JobStatus.draft, review: ReviewState.pending),
    job(23, 'Easy Money Agent', '', 'Unknown (sample)', 'sales', 'cairo', status: JobStatus.archived, review: ReviewState.rejected, reason: 'Looks suspicious'),
    job(22, 'Growth Marketer', '', 'Atlas Learning (sample)', 'marketing', 'dubai', status: JobStatus.draft, review: ReviewState.pending, body: ''),
  ];
}

List<AuditEntry> seedAudit(DateTime now) => [
  for (var i = 0; i < 18; i++)
    AuditEntry(
      id: 'log-$i',
      at: now.subtract(Duration(hours: 7 * i + 2)),
      actor: i.isEven ? 'Demo Admin' : 'Second Admin',
      action: const [
        AuditAction.jobPublished,
        AuditAction.jobUpdated,
        AuditAction.jobCreated,
        AuditAction.categorySaved,
        AuditAction.jobClosed,
        AuditAction.jobArchived,
      ][i % 6],
      subject: i % 6 == 3 ? 'Design & Creative' : 'Sample job ${18 - i}',
    ),
];
