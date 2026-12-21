class DailyActivityModel {
  final DateTime date;
  final int pointsEarned;

  const DailyActivityModel({required this.date, required this.pointsEarned});

  factory DailyActivityModel.fromJson(Map<String, dynamic> json) {
    final rawDate = (json['activity_date'] ?? '').toString();
    final parsed = DateTime.tryParse(rawDate)?.toLocal() ?? DateTime.now();
    return DailyActivityModel(
      date: DateTime(parsed.year, parsed.month, parsed.day),
      pointsEarned: (json['points_earned'] as num?)?.toInt() ?? 0,
    );
  }
}

class StreakStats {
  final int currentStreak;
  final int longestStreak;
  final int activeDays;
  final Map<String, int> activityByDate;

  const StreakStats({
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.activeDays = 0,
    this.activityByDate = const {},
  });
}

class StreakDateHelper {
  StreakDateHelper._();

  static String toKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
