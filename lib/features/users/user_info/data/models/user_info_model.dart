import 'package:joby/core/helpers/extensions.dart';
import 'package:joby/core/helpers/location_helper.dart';

class UserInfoModel {
  final String? id;
  final String name;
  final String jobCategory;
  final String jobTitle;
  final String level;
  final String typeOfWork;
  final String whatsapp;
  final String? linkedin;
  final String? github;
  final String? behance;
  final String? cvUrl;
  final String? avatarUrl;
  final int totalPoints;
  final String? lastCheckIn;
  final String locationName;
  final double latitude;
  final double longitude;

  UserInfoModel({
    this.id,
    required this.name,
    required this.jobCategory,
    required this.jobTitle,
    required this.level,
    required this.typeOfWork,
    required this.whatsapp,
    this.linkedin,
    this.github,
    this.behance,
    this.cvUrl,
    this.avatarUrl,
    this.totalPoints = 0,
    this.lastCheckIn,
    required this.locationName,
    required this.latitude,
    required this.longitude,
  });

  UserInfoModel copyWith({
    String? id,
    String? name,
    String? jobCategory,
    String? jobTitle,
    String? level,
    String? typeOfWork,
    String? whatsapp,
    String? linkedin,
    String? github,
    String? behance,
    String? cvUrl,
    String? avatarUrl,
    int? totalPoints,
    String? lastCheckIn,
    String? locationName,
    double? latitude,
    double? longitude,
  }) {
    return UserInfoModel(
      id: id ?? this.id,
      name: name ?? this.name,
      jobCategory: jobCategory ?? this.jobCategory,
      jobTitle: jobTitle ?? this.jobTitle,
      level: level ?? this.level,
      typeOfWork: typeOfWork ?? this.typeOfWork,
      whatsapp: whatsapp ?? this.whatsapp,
      linkedin: linkedin ?? this.linkedin,
      github: github ?? this.github,
      behance: behance ?? this.behance,
      cvUrl: cvUrl ?? this.cvUrl,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      totalPoints: totalPoints ?? this.totalPoints,
      lastCheckIn: lastCheckIn ?? this.lastCheckIn,
      locationName: locationName ?? this.locationName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  String get displayShortName {
    if (name.trim().isEmpty) return "";
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.take(2).join(" ").toTitleCase();
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) "id": id,
      "name": name,
      "job_category": jobCategory,
      "job_title": jobTitle,
      "level": level,
      "work_type": typeOfWork,
      "whatsapp": whatsapp,
      if (linkedin != null && linkedin!.isNotEmpty) "linkedin": linkedin,
      if (github != null && github!.isNotEmpty) "github": github,
      if (behance != null && behance!.isNotEmpty) "behance": behance,
      if (cvUrl != null) "cv_url": cvUrl,
      if (avatarUrl != null) "avatar_url": avatarUrl,
      "total_points": totalPoints,
      if (lastCheckIn != null) "last_check_in": lastCheckIn,
      "location_name": LocationHelper.normalizeLocationName(locationName),
      "latitude": latitude,
      "longitude": longitude,
    };
  }

  static String _normalizeLabel(dynamic raw) {
    final value = (raw ?? "").toString().replaceAll('-', ' ').trim();
    if (value.isEmpty) return "";
    return value.toTitleCase();
  }

  factory UserInfoModel.fromJson(Map<String, dynamic> json) {
    return UserInfoModel(
      id: json["id"]?.toString(),
      name: json["name"] ?? "",
      jobCategory: json["job_category"] ?? "",
      jobTitle: json["job_title"] ?? "",
      level: _normalizeLabel(json["level"]),
      typeOfWork: _normalizeLabel(json["work_type"]),
      whatsapp: json["whatsapp"] ?? "",
      linkedin: json["linkedin"],
      github: json["github"],
      behance: json["behance"],
      cvUrl: json["cv_url"],
      avatarUrl: json["avatar_url"],
      totalPoints: json["total_points"] ?? 0,
      lastCheckIn: json["last_check_in"],
      locationName: LocationHelper.normalizeLocationName(
        json["location_name"] ?? "",
      ),
      latitude: (json["latitude"] as num?)?.toDouble() ?? 0.0,
      longitude: (json["longitude"] as num?)?.toDouble() ?? 0.0,
    );
  }
}
