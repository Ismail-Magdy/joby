import 'package:equatable/equatable.dart';

/// A company that has had a job here.
class Company extends Equatable {
  const Company(this.id, this.name, {this.logoKey});

  final String id;
  final String name;
  final String? logoKey;

  @override
  List<Object?> get props => [id, name, logoKey];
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

/// The locations seeded in the database (`apps/api/migrations`). Change both
/// together.
const List<JobLocation> jobLocations = [
  JobLocation('cairo', 'Cairo', 'القاهرة'),
  JobLocation('giza', 'Giza', 'الجيزة'),
  JobLocation('alexandria', 'Alexandria', 'الإسكندرية'),
  JobLocation('mansoura', 'Mansoura', 'المنصورة'),
  JobLocation('riyadh', 'Riyadh', 'الرياض'),
  JobLocation('dubai', 'Dubai', 'دبي'),
];
