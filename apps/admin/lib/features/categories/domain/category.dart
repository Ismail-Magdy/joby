import 'package:equatable/equatable.dart';

class Category extends Equatable {
  const Category({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    this.active = true,
    this.jobCount = 0,
  });

  final String id;
  final String nameEn;
  final String nameAr;

  /// Inactive categories cannot be picked for new jobs.
  final bool active;
  final int jobCount;

  String name(String languageCode) => languageCode == 'ar' ? nameAr : nameEn;

  @override
  List<Object?> get props => [id, nameEn, nameAr, active, jobCount];
}
