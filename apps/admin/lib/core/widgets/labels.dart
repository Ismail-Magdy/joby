import '../../features/audit/domain/audit_entry.dart';
import '../../features/jobs/domain/job.dart';
import '../../features/jobs/domain/job_rules.dart';
import '../../l10n/app_localizations.dart';
import '../data/app_failure.dart';

/// Localized names for domain values.
extension Labels on AppLocalizations {
  String jobStatus(JobStatus value) => switch (value) {
    JobStatus.draft => statusDraft,
    JobStatus.published => statusPublished,
    JobStatus.expired => statusExpired,
    JobStatus.archived => statusArchived,
  };

  String visibility(JobVisibility value) => switch (value) {
    JobVisibility.public => visibilityPublic,
    JobVisibility.locked => visibilityLocked,
  };

  String jobType(JobType value) => switch (value) {
    JobType.fullTime => typeFullTime,
    JobType.partTime => typePartTime,
    JobType.contract => typeContract,
    JobType.internship => typeInternship,
  };

  String workMode(WorkMode value) => switch (value) {
    WorkMode.onSite => modeOnSite,
    WorkMode.remote => modeRemote,
    WorkMode.hybrid => modeHybrid,
  };

  String level(ExperienceLevel value) => switch (value) {
    ExperienceLevel.junior => levelJunior,
    ExperienceLevel.mid => levelMid,
    ExperienceLevel.senior => levelSenior,
    ExperienceLevel.lead => levelLead,
  };

  String jobField(JobField value) => switch (value) {
    JobField.title => fieldTitleEn,
    JobField.company => fieldCompany,
    JobField.category => fieldCategory,
    JobField.location => fieldLocation,
    JobField.description => fieldDescriptionEn,
    JobField.applyUrl => fieldApplyUrl,
    JobField.expiresAt => fieldExpiresAt,
  };

  String auditAction(AuditAction value) => switch (value) {
    AuditAction.jobCreated => auditJobCreated,
    AuditAction.jobUpdated => auditJobUpdated,
    AuditAction.jobPublished => auditJobPublished,
    AuditAction.jobClosed => auditJobClosed,
    AuditAction.jobArchived => auditJobArchived,
    AuditAction.jobRestored => auditJobRestored,
    AuditAction.jobDeleted => auditJobDeleted,
    AuditAction.jobRejected => auditJobRejected,
    AuditAction.jobReopened => auditJobReopened,
    AuditAction.jobLocked => auditJobLocked,
    AuditAction.jobUnlocked => auditJobUnlocked,
    AuditAction.categorySaved => auditCategorySaved,
    AuditAction.categoryDeleted => auditCategoryDeleted,
    AuditAction.adminInvited => auditAdminInvited,
    AuditAction.adminRemoved => auditAdminRemoved,
    AuditAction.jobUnpublished => auditJobUnpublished,
    AuditAction.sourceSaved => auditSourceSaved,
    AuditAction.sourceDeleted => auditSourceDeleted,
    AuditAction.feedbackUpdated => auditFeedbackUpdated,
    AuditAction.feedbackDeleted => auditFeedbackDeleted,
    AuditAction.pdfImported => auditPdfImported,
  };

  String failure(FailureCode code) => switch (code) {
    FailureCode.network => errorNetwork,
    FailureCode.server => errorServer,
    FailureCode.invalidInput => errorInvalidInput,
    FailureCode.notAllowed => errorNotAllowed,
    FailureCode.notAnAdmin => errorNotAnAdmin,
    FailureCode.sessionExpired => errorSessionExpired,
    FailureCode.lastAdmin => errorLastAdmin,
    FailureCode.duplicateEmail => errorDuplicateEmail,
    FailureCode.duplicateCategory => errorDuplicateCategory,
    FailureCode.categoryInUse => errorCategoryInUse,
    FailureCode.incompleteJob => errorIncompleteJob,
    FailureCode.notFound => errorNotFound,
    FailureCode.tooManyAttempts => errorTooManyAttempts,
    FailureCode.importUnavailable => errorImportUnavailable,
    FailureCode.aiQuota => errorAiQuota,
    FailureCode.aiFailed => errorAiFailed,
  };
}
