import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby/features/company/home/data/repos/company_home_repo.dart';
import 'package:joby/features/users/user_info/data/models/user_info_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'company_home_state.dart';

class CompanyHomeCubit extends Cubit<CompanyHomeState> {
  final CompanyHomeRepo repo;

  // Active filters ('All' / 'All Levels' show every candidate)
  String selectedCategory = "All";
  String selectedLevel = "All Levels";

  // Pagination tracking
  static const int _pageSize = 10;
  int _currentPage = 0;
  bool _isFetchingMore = false;

  CompanyHomeCubit({required this.repo}) : super(CompanyHomeInitial());

  List<UserInfoModel> _filterCandidates(
    List<UserInfoModel> candidates,
    String category,
    String level,
  ) {
    final filterByCategory = category != "All";
    final filterByLevel = level != "All Levels";
    if (!filterByCategory && !filterByLevel) return candidates;

    final targetCategory = category.trim().toLowerCase();
    final targetLevel = level.replaceAll('-', ' ').trim().toLowerCase();

    return candidates.where((c) {
      if (filterByCategory &&
          c.jobCategory.trim().toLowerCase() != targetCategory) {
        return false;
      }
      if (filterByLevel &&
          c.level.replaceAll('-', ' ').trim().toLowerCase() != targetLevel) {
        return false;
      }
      return true;
    }).toList();
  }

  ///
  Future<void> fetchSeekers() async {
    _currentPage = 0;
    _isFetchingMore = false;

    Set<String> currentSaved = {};
    List<UserInfoModel>? existingSavedProfiles;
    final bool alreadyHaveSaved = state is CompanyHomeLoaded;

    if (alreadyHaveSaved) {
      final loadedState = state as CompanyHomeLoaded;
      currentSaved = loadedState.savedSeekerIds;
      existingSavedProfiles = loadedState.savedSeekerProfiles;
    }

    emit(CompanyHomeLoading());

    // Start both futures simultaneously (parallel I/O)
    final seekersFuture = repo.getSeekers(page: _currentPage);
    final savedFuture = alreadyHaveSaved ? null : repo.getSavedSeekerIds();

    // Await saved IDs if needed (runs in parallel with seekersFuture)
    if (savedFuture != null) {
      final savedResult = await savedFuture;
      savedResult.fold((error) => null, (saved) => currentSaved = saved);
    }

    // Await seekers
    final result = await seekersFuture;

    result.fold(
      (error) => emit(CompanyHomeError(error)),
      (seekers) => emit(
        CompanyHomeLoaded(
          allCandidates: seekers,
          seekers: _filterCandidates(seekers, selectedCategory, selectedLevel),
          selectedCategory: selectedCategory,
          selectedLevel: selectedLevel,
          savedSeekerIds: currentSaved,
          savedSeekerProfiles: existingSavedProfiles,
          hasReachedMax: seekers.length < _pageSize,
        ),
      ),
    );
  }

  ///
  Future<void> fetchNextPage() async {
    if (state is! CompanyHomeLoaded) return;
    final currentState = state as CompanyHomeLoaded;
    if (currentState.hasReachedMax || _isFetchingMore) return;

    _isFetchingMore = true;
    emit(currentState.copyWith(isLoadingMore: true));

    final nextPage = _currentPage + 1;

    final result = await repo.getSeekers(page: nextPage);

    result.fold(
      (error) {
        emit(currentState.copyWith(isLoadingMore: false));
      },
      (newSeekers) {
        _currentPage = nextPage;
        final updatedAll = List.of(currentState.allCandidates)
          ..addAll(newSeekers);
        emit(
          currentState.copyWith(
            allCandidates: updatedAll,
            seekers: _filterCandidates(
              updatedAll,
              selectedCategory,
              selectedLevel,
            ),
            isLoadingMore: false,
            hasReachedMax: newSeekers.length < _pageSize,
          ),
        );
      },
    );

    _isFetchingMore = false;
  }

  /// Fetch full profiles for saved seeker IDs from Supabase
  Future<void> fetchSavedSeekers() async {
    if (state is! CompanyHomeLoaded) return;
    final currentState = state as CompanyHomeLoaded;

    if (currentState.savedSeekerIds.isEmpty) {
      emit(currentState.copyWith(savedSeekerProfiles: []));
      return;
    }

    final result = await repo.getSeekersByIds(currentState.savedSeekerIds);
    // Only emit if state hasn't changed underneath us
    if (state is! CompanyHomeLoaded) return;
    result.fold(
      (error) => null, // Keep current profiles on error
      (profiles) => emit(
        (state as CompanyHomeLoaded).copyWith(savedSeekerProfiles: profiles),
      ),
    );
  }

  /// Record a profile view in the Supabase database
  Future<void> recordProfileView(String seekerId) async {
    final companyId = Supabase.instance.client.auth.currentUser?.id;
    if (companyId == null) return;

    await Supabase.instance.client.from('profile_views').insert({
      'company_id': companyId,
      'seeker_id': seekerId,
    });
  }

  /// Instant in-memory category selection
  void selectCategory(String category) {
    if (selectedCategory == category) return;
    selectedCategory = category;

    if (state is CompanyHomeLoaded) {
      final currentState = state as CompanyHomeLoaded;
      emit(
        currentState.copyWith(
          selectedCategory: category,
          seekers: _filterCandidates(
            currentState.allCandidates,
            category,
            selectedLevel,
          ),
        ),
      );
    }
  }

  /// Instant in-memory experience level selection
  void selectLevel(String level) {
    if (selectedLevel == level) return;
    selectedLevel = level;

    if (state is CompanyHomeLoaded) {
      final currentState = state as CompanyHomeLoaded;
      emit(
        currentState.copyWith(
          selectedLevel: level,
          seekers: _filterCandidates(
            currentState.allCandidates,
            selectedCategory,
            level,
          ),
        ),
      );
    }
  }

  void toggleBookmark(String uniqueId) {
    if (state is CompanyHomeLoaded) {
      final currentState = state as CompanyHomeLoaded;
      final newSaved = Set<String>.from(currentState.savedSeekerIds);
      List<UserInfoModel>? updatedProfiles =
          currentState.savedSeekerProfiles != null
          ? List<UserInfoModel>.from(currentState.savedSeekerProfiles!)
          : null;

      final isCurrentlySaved = newSaved.contains(uniqueId);

      if (isCurrentlySaved) {
        newSaved.remove(uniqueId);
        updatedProfiles?.removeWhere((s) => s.id == uniqueId);
      } else {
        newSaved.add(uniqueId);
        // Add to saved profiles if we have the full profile loaded
        if (updatedProfiles != null) {
          final matches = currentState.allCandidates.where(
            (s) => s.id == uniqueId,
          );
          if (matches.isNotEmpty) {
            updatedProfiles.add(matches.first);
          }
        }
      }

      emit(
        currentState.copyWith(
          savedSeekerIds: newSaved,
          savedSeekerProfiles: updatedProfiles,
        ),
      );

      repo.toggleSavedSeeker(uniqueId, !isCurrentlySaved);
    }
  }
}
