import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby/core/di/dependency_injection.dart';
import 'package:joby/features/users/profile_views/data/models/profile_view_model.dart';
import 'package:joby/features/users/profile_views/manager/profile_views_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileViewsCubit extends Cubit<ProfileViewsState> {
  ProfileViewsCubit() : super(ProfileViewsInitial());

  static const String _lastSettingsTabOpenedKey =
      'last_settings_tab_opened_at';
  static const String _lastProfileViewsOpenedKey =
      'last_profile_views_opened_at';

  final ValueNotifier<bool> hasUnseenForSettingsTab = ValueNotifier<bool>(
    false,
  );
  final ValueNotifier<int> unseenViewsCount = ValueNotifier<int>(0);

  List<DateTime> _rawViewTimestamps = const [];

  SharedPreferences get _prefs => getIt<SharedPreferences>();

  void _recomputeBadges() {
    final lastSettingsStr = _prefs.getString(_lastSettingsTabOpenedKey);
    final lastViewsStr = _prefs.getString(_lastProfileViewsOpenedKey);

    final lastSettingsAt = lastSettingsStr != null
        ? DateTime.tryParse(lastSettingsStr)
        : null;
    final lastViewsAt = lastViewsStr != null
        ? DateTime.tryParse(lastViewsStr)
        : null;

    hasUnseenForSettingsTab.value = _rawViewTimestamps.any(
      (dt) => lastSettingsAt == null || dt.isAfter(lastSettingsAt),
    );

    unseenViewsCount.value = _rawViewTimestamps
        .where((dt) => lastViewsAt == null || dt.isAfter(lastViewsAt))
        .length;
  }

  /// Stage 2: User tapped the Settings tab — clear the bottom nav red dot immediately.
  Future<void> markSettingsTabOpened() async {
    await _prefs.setString(
      _lastSettingsTabOpenedKey,
      DateTime.now().toIso8601String(),
    );
    hasUnseenForSettingsTab.value = false;
  }

  /// Stage 3: User tapped Profile Views inside Settings — clear all view badges.
  Future<void> markProfileViewsOpened() async {
    final nowIso = DateTime.now().toIso8601String();
    await _prefs.setString(_lastSettingsTabOpenedKey, nowIso);
    await _prefs.setString(_lastProfileViewsOpenedKey, nowIso);
    hasUnseenForSettingsTab.value = false;
    unseenViewsCount.value = 0;
  }

  Future<void> fetchViews() async {
    emit(ProfileViewsLoading());
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) {
        emit(ProfileViewsError("User Not Authenticated"));
        return;
      }

      final data = await Supabase.instance.client
          .from('profile_views')
          .select("viewed_at, companies(id, name, avatar_url)")
          .eq('seeker_id', userId)
          .order('viewed_at', ascending: false);

      if (data.isEmpty) {
        _rawViewTimestamps = const [];
        _recomputeBadges();
        emit(ProfileViewsEmpty());
      } else {
        final rawViews = data.map((e) => ProfileViewModel.fromJson(e)).toList();
        _rawViewTimestamps = rawViews.map((v) => v.viewedAt).toList();
        _recomputeBadges();

        final List<ProfileViewModel> uniqueViews = [];
        for (var view in rawViews) {
          if (uniqueViews.isEmpty) {
            uniqueViews.add(view);
          } else {
            if (uniqueViews.last.companyId == view.companyId) {
              uniqueViews.last.viewCount++;
            } else {
              uniqueViews.add(view);
            }
          }
        }

        if (!isClosed) {
          emit(ProfileViewsLoaded(views: uniqueViews));
        }
      }
    } catch (e) {
      if (!isClosed) {
        emit(ProfileViewsError("Failed to Load Profile Views"));
      }
    }
  }

  @override
  Future<void> close() {
    hasUnseenForSettingsTab.dispose();
    unseenViewsCount.dispose();
    return super.close();
  }
}
