import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/repos/streak_repo.dart';
import 'streak_state.dart';

class StreakCubit extends Cubit<StreakState> {
  final StreakRepo streakRepo;

  StreakCubit({required this.streakRepo}) : super(StreakInitial());

  Future<void> loadStreak({bool recordOpen = false}) async {
    if (state is StreakInitial) {
      emit(StreakLoading());
    }

    if (recordOpen) {
      await streakRepo.recordDailyActivity(points: 0);
    }

    final result = await streakRepo.fetchActivityHistory(days: 365);
    if (isClosed) return;

    await result.fold((error) async => emit(StreakError(error)), (rows) async {
      var stats = streakRepo.computeStats(rows);
      final bonus = await streakRepo.awardSevenDayBonusIfEligible(
        stats.currentStreak,
      );

      if (bonus != null) {
        final refreshed = await streakRepo.fetchActivityHistory(days: 365);
        refreshed.fold(
          (_) {},
          (updatedRows) => stats = streakRepo.computeStats(updatedRows),
        );
      }

      if (!isClosed) {
        emit(StreakLoaded(stats: stats, bonusAwarded: bonus));
      }
    });
  }
}
