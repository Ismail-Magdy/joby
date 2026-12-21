import 'package:dartz/dartz.dart';
import '../models/daily_activity_model.dart';

abstract class StreakRepo {
  Future<void> recordDailyActivity({int points = 0});
  Future<Either<String, List<DailyActivityModel>>> fetchActivityHistory({
    int days = 365,
  });
  StreakStats computeStats(List<DailyActivityModel> rows);
  Future<int?> awardSevenDayBonusIfEligible(int currentStreak);
}
