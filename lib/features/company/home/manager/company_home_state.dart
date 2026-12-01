import 'package:joby/features/users/user_info/data/models/user_info_model.dart';

abstract class CompanyHomeState {}

class CompanyHomeInitial extends CompanyHomeState {}

class CompanyHomeLoading extends CompanyHomeState {}

class CompanyHomeLoaded extends CompanyHomeState {
  final List<UserInfoModel> allCandidates;
  final List<UserInfoModel> seekers;
  final String selectedCategory;
  final Set<String> savedSeekerIds;
  final List<UserInfoModel>? savedSeekerProfiles;
  final bool hasReachedMax;
  final bool isLoadingMore;

  CompanyHomeLoaded({
    required this.allCandidates,
    required this.seekers,
    this.selectedCategory = "All",
    this.savedSeekerIds = const {},
    this.savedSeekerProfiles,
    this.hasReachedMax = false,
    this.isLoadingMore = false,
  });

  CompanyHomeLoaded copyWith({
    List<UserInfoModel>? allCandidates,
    List<UserInfoModel>? seekers,
    String? selectedCategory,
    Set<String>? savedSeekerIds,
    List<UserInfoModel>? savedSeekerProfiles,
    bool? hasReachedMax,
    bool? isLoadingMore,
  }) {
    return CompanyHomeLoaded(
      allCandidates: allCandidates ?? this.allCandidates,
      seekers: seekers ?? this.seekers,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      savedSeekerIds: savedSeekerIds ?? this.savedSeekerIds,
      savedSeekerProfiles: savedSeekerProfiles ?? this.savedSeekerProfiles,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class CompanyHomeError extends CompanyHomeState {
  final String message;
  CompanyHomeError(this.message);
}
