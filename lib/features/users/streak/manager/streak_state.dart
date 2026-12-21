import '../data/models/daily_activity_model.dart';

abstract class StreakState {}

class StreakInitial extends StreakState {}

class StreakLoading extends StreakState {}

class StreakLoaded extends StreakState {
  final StreakStats stats;
  final int? bonusAwarded;

  StreakLoaded({required this.stats, this.bonusAwarded});
}

class StreakError extends StreakState {
  final String message;
  StreakError(this.message);
}
