import 'package:equatable/equatable.dart';

/// A company registered on JOBY.
class Company extends Equatable {
  const Company(this.id, this.name);

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

class JobLocation extends Equatable {
  const JobLocation(this.id, this.nameEn, this.nameAr);

  final String id;
  final String nameEn;
  final String nameAr;

  String name(String languageCode) => languageCode == 'ar' ? nameAr : nameEn;

  @override
  List<Object?> get props => [id, nameEn, nameAr];
}

/// A short starting list. The real list is an open product decision.
const List<JobLocation> jobLocations = [
  JobLocation('cairo', 'Cairo', 'القاهرة'),
  JobLocation('giza', 'Giza', 'الجيزة'),
  JobLocation('alexandria', 'Alexandria', 'الإسكندرية'),
  JobLocation('mansoura', 'Mansoura', 'المنصورة'),
  JobLocation('riyadh', 'Riyadh', 'الرياض'),
  JobLocation('dubai', 'Dubai', 'دبي'),
];
