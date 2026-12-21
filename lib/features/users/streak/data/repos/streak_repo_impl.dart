import 'package:dartz/dartz.dart';
import 'package:joby/core/errors/error_handler.dart';
import 'package:joby/features/users/points/data/repos/points_repo.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/daily_activity_model.dart';
import 'streak_repo.dart';

class StreakRepoImpl implements StreakRepo {
  final SupabaseClient supabaseClient;
  final SharedPreferences sharedPrefs;
  final PointsRepo pointsRepo;

  static const int sevenDayBonusPoints = 50;

  StreakRepoImpl({
    required this.supabaseClient,
    required this.sharedPrefs,
    required this.pointsRepo,
  });

  @override
  Future<void> recordDailyActivity({int points = 0}) async {
    try {
      final userId = supabaseClient.auth.currentUser?.id;
      if (userId == null) return;

      final todayKey = StreakDateHelper.toKey(DateTime.now());
      final openPingKey = 'streak_daily_open_ping_$userId';

      if (points <= 0) {
        if (sharedPrefs.getString(openPingKey) == todayKey) {
          return;
        }
      }

      await supabaseClient.rpc(
        'record_daily_activity',
        params: {'p_points': points},
      );

      if (points <= 0) {
        await sharedPrefs.setString(openPingKey, todayKey);
      }
    } catch (_) {
      // Non-critical telemetry; fail silently
    }
  }

  @override
  Future<Either<String, List<DailyActivityModel>>> fetchActivityHistory({
    int days = 365,
  }) async {
    try {
      final userId = supabaseClient.auth.currentUser?.id;
      if (userId == null) return const Left('User is not authenticated');

      final cutoff = StreakDateHelper.dateOnly(
        DateTime.now().subtract(Duration(days: days)),
      );
      final cutoffKey = StreakDateHelper.toKey(cutoff);

      final response = await supabaseClient
          .from('user_daily_activity')
          .select('activity_date, points_earned')
          .eq('user_id', userId)
          .gte('activity_date', cutoffKey)
          .order('activity_date', ascending: true);

      final list = List<Map<String, dynamic>>.from(response as List);
      final models = list.map(DailyActivityModel.fromJson).toList();
      return Right(models);
    } catch (e) {
      return Left(ErrorHandler.handleError(e));
    }
  }

  @override
  StreakStats computeStats(List<DailyActivityModel> rows) {
    final Map<String, int> activityByDate = {};
    for (final row in rows) {
      final key = StreakDateHelper.toKey(row.date);
      activityByDate[key] = (activityByDate[key] ?? 0) + row.pointsEarned;
    }

    if (activityByDate.isEmpty) {
      return const StreakStats();
    }

    final activeDays = activityByDate.length;

    // Compute currentStreak ending today (or yesterday if today not logged yet)
    final today = StreakDateHelper.dateOnly(DateTime.now());
    final yesterday = today.subtract(const Duration(days: 1));

    DateTime? cursor;
    if (activityByDate.containsKey(StreakDateHelper.toKey(today))) {
      cursor = today;
    } else if (activityByDate.containsKey(StreakDateHelper.toKey(yesterday))) {
      cursor = yesterday;
    }

    int currentStreak = 0;
    while (cursor != null &&
        activityByDate.containsKey(StreakDateHelper.toKey(cursor))) {
      currentStreak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    // Compute longestStreak across sorted unique active dates
    final sortedDates = activityByDate.keys.map(DateTime.parse).toList()
      ..sort();

    int longestStreak = 0;
    int run = 0;
    DateTime? prev;
    for (final dt in sortedDates) {
      final normalized = StreakDateHelper.dateOnly(dt);
      if (prev != null && normalized.difference(prev).inDays == 1) {
        run++;
      } else {
        run = 1;
      }
      if (run > longestStreak) longestStreak = run;
      prev = normalized;
    }

    return StreakStats(
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      activeDays: activeDays,
      activityByDate: activityByDate,
    );
  }

  @override
  Future<int?> awardSevenDayBonusIfEligible(int currentStreak) async {
    try {
      final userId = supabaseClient.auth.currentUser?.id;
      if (userId == null) return null;

      final milestoneKey = 'streak_last_bonus_milestone_$userId';
      final lastMilestone = sharedPrefs.getInt(milestoneKey) ?? 0;

      // Reset milestone tracker if user's streak restarted below previous milestone
      if (currentStreak < lastMilestone) {
        await sharedPrefs.setInt(milestoneKey, 0);
      }

      if (currentStreak >= 7 &&
          currentStreak % 7 == 0 &&
          currentStreak > (sharedPrefs.getInt(milestoneKey) ?? 0)) {
        final addResult = await pointsRepo.addPoints(sevenDayBonusPoints);
        if (addResult.isRight()) {
          await sharedPrefs.setInt(milestoneKey, currentStreak);
          return sevenDayBonusPoints;
        }
      }
    } catch (_) {
      // Ignore bonus errors silently
    }
    return null;
  }
}
