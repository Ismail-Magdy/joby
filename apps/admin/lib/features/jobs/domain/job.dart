import 'dart:typed_data';

import 'package:equatable/equatable.dart';

enum JobStatus { draft, published, expired, archived }

enum JobVisibility { public, locked }

enum JobType { fullTime, partTime, contract, internship }

enum WorkMode { onSite, remote, hybrid }

enum ExperienceLevel { junior, mid, senior, lead }

/// Where a job came from.
enum JobSource { manual, automation }

enum ReviewState { none, pending, rejected }

/// A job as administrators see it, with every field.
class Job extends Equatable {
  const Job({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.titleEn = '',
    this.titleAr = '',
    this.companyName = '',
    this.companyLogo,
    this.companyLogoKey,
    this.logoRemoved = false,
    this.categoryId,
    this.locationId,
    this.type = JobType.fullTime,
    this.mode = WorkMode.onSite,
    this.level = ExperienceLevel.mid,
    this.descriptionEn = '',
    this.descriptionAr = '',
    this.requirementsEn = '',
    this.requirementsAr = '',
    this.salaryText = '',
    this.applyUrl = '',
    this.expiresAt,
    this.status = JobStatus.draft,
    this.visibility = JobVisibility.public,
    this.source = JobSource.manual,
    this.sourceUrl = '',
    this.review = ReviewState.none,
    this.rejectionReason = '',
    this.views = 0,
    this.applyClicks = 0,
  });

  final String id;
  final String titleEn;
  final String titleAr;

  final String companyName;

  /// A newly chosen logo, not uploaded yet.
  final Uint8List? companyLogo;

  /// The stored logo of the company.
  final String? companyLogoKey;

  /// The administrator asked to remove the stored logo.
  final bool logoRemoved;
  final String? categoryId;
  final String? locationId;
  final JobType type;
  final WorkMode mode;
  final ExperienceLevel level;

  /// Plain text. `## ` starts a heading and `- ` a bullet.
  final String descriptionEn;
  final String descriptionAr;
  final String requirementsEn;
  final String requirementsAr;

  /// Free text, such as "Negotiable". Empty when not stated.
  final String salaryText;
  final String applyUrl;
  final DateTime? expiresAt;
  final JobStatus status;
  final JobVisibility visibility;
  final JobSource source;
  final String sourceUrl;
  final ReviewState review;
  final String rejectionReason;
  final int views;
  final int applyClicks;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// A published job past its closing date counts as expired.
  JobStatus statusOn(DateTime today) {
    final end = expiresAt;
    if (status == JobStatus.published && end != null && end.isBefore(today)) {
      return JobStatus.expired;
    }
    return status;
  }

  Job copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? titleEn,
    String? titleAr,
    String? categoryId,
    DateTime? expiresAt,
    JobStatus? status,
    JobVisibility? visibility,
    ReviewState? review,
    String? rejectionReason,
    int? views,
    int? applyClicks,
  }) {
    return Job(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      titleEn: titleEn ?? this.titleEn,
      titleAr: titleAr ?? this.titleAr,
      companyName: companyName,
      companyLogo: companyLogo,
      companyLogoKey: companyLogoKey,
      logoRemoved: logoRemoved,
      categoryId: categoryId ?? this.categoryId,
      locationId: locationId,
      type: type,
      mode: mode,
      level: level,
      descriptionEn: descriptionEn,
      descriptionAr: descriptionAr,
      requirementsEn: requirementsEn,
      requirementsAr: requirementsAr,
      salaryText: salaryText,
      applyUrl: applyUrl,
      expiresAt: expiresAt ?? this.expiresAt,
      status: status ?? this.status,
      visibility: visibility ?? this.visibility,
      source: source,
      sourceUrl: sourceUrl,
      review: review ?? this.review,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      views: views ?? this.views,
      applyClicks: applyClicks ?? this.applyClicks,
    );
  }

  @override
  List<Object?> get props => [
    id,
    titleEn,
    titleAr,
    companyName,
    companyLogo,
    companyLogoKey,
    logoRemoved,
    categoryId,
    locationId,
    type,
    mode,
    level,
    descriptionEn,
    descriptionAr,
    requirementsEn,
    requirementsAr,
    salaryText,
    applyUrl,
    expiresAt,
    status,
    visibility,
    source,
    sourceUrl,
    review,
    rejectionReason,
    views,
    applyClicks,
    createdAt,
    updatedAt,
  ];
}
