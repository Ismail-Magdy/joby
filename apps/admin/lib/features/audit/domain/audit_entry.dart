import 'package:equatable/equatable.dart';

enum AuditAction {
  jobCreated,
  jobUpdated,
  jobPublished,
  jobClosed,
  jobArchived,
  jobRestored,
  jobDeleted,
  jobRejected,
  jobReopened,
  jobLocked,
  jobUnlocked,
  categorySaved,
  categoryDeleted,
  adminInvited,
  adminRemoved,
  jobUnpublished,
  sourceSaved,
  sourceDeleted,
  feedbackUpdated,
  feedbackDeleted,
  pdfImported,
}

class AuditEntry extends Equatable {
  const AuditEntry({
    required this.id,
    required this.at,
    required this.actor,
    required this.action,
    required this.subject,
  });

  final String id;
  final DateTime at;

  /// The administrator's name at the time of the action.
  final String actor;
  final AuditAction action;
  final String subject;

  @override
  List<Object?> get props => [id, at, actor, action, subject];
}
