import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/themes/app_colors.dart';
import '../../data/models/daily_activity_model.dart';

class StreakHeatmapCard extends StatefulWidget {
  final StreakStats stats;

  const StreakHeatmapCard({super.key, required this.stats});

  @override
  State<StreakHeatmapCard> createState() => _StreakHeatmapCardState();
}

class _StreakHeatmapCardState extends State<StreakHeatmapCard> {
  final ScrollController _horizontalController = ScrollController();

  static const int _weeksToShow = 26; // ~6 months
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToLatest());
  }

  @override
  void didUpdateWidget(covariant StreakHeatmapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stats.activeDays != widget.stats.activeDays) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToLatest());
    }
  }

  void _scrollToLatest() {
    if (!mounted || !_horizontalController.hasClients) return;
    _horizontalController.jumpTo(
      _horizontalController.position.maxScrollExtent,
    );
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    super.dispose();
  }

  int _levelForPoints(int? points) {
    if (points == null) return 0;
    if (points >= 60) return 4;
    if (points >= 30) return 3;
    if (points >= 10) return 2;
    return 1;
  }

  Color _colorForLevel(int level, bool isDark) {
    switch (level) {
      case 0:
        return isDark
            ? Colors.white.withValues(alpha: 0.08)
            : const Color(0xFFF1F5F9);
      case 1:
        return AppColors.primaryColor.withValues(alpha: 0.20);
      case 2:
        return AppColors.primaryColor.withValues(alpha: 0.45);
      case 3:
        return AppColors.primaryColor.withValues(alpha: 0.72);
      default:
        return AppColors.primaryColor;
    }
  }

  void _onCellTap(DateTime date, int? points) {
    final label = '${_months[date.month - 1]} ${date.day}';
    final detail = points == null
        ? 'No activity'
        : (points > 0 ? '$points pts' : 'Active');

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '$label • $detail',
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: .w600,
              color: Colors.white,
            ),
          ),
          backgroundColor: const Color(0xFF0A2540),
          behavior: .floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(borderRadius: .circular(12.r)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == .dark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.grey.shade200;
    final labelColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    final today = StreakDateHelper.dateOnly(DateTime.now());
    // Align grid so each column starts on Sunday (weekday % 7 == 0)
    final daysSinceSunday = today.weekday % 7;
    final currentWeekSunday = today.subtract(Duration(days: daysSinceSunday));
    final startSunday = currentWeekSunday.subtract(
      const Duration(days: (_weeksToShow - 1) * 7),
    );

    final double cellSize = 14.w;
    final double cellGap = 4.w;
    final double colStep = cellSize + cellGap;

    return Container(
      padding: .all(18.w),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: .circular(20.r),
        border: .all(color: borderColor),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          // Top 3 stats row
          Row(
            children: [
              Expanded(
                child: _StatMetric(
                  label: 'Current Streak',
                  value: '${widget.stats.currentStreak}d',
                  isDark: isDark,
                ),
              ),
              Expanded(
                child: _StatMetric(
                  label: 'Longest Streak',
                  value: '${widget.stats.longestStreak}d',
                  isDark: isDark,
                ),
              ),
              Expanded(
                child: _StatMetric(
                  label: 'Active Days',
                  value: '${widget.stats.activeDays}',
                  isDark: isDark,
                ),
              ),
            ],
          ),
          verticalSpace(18),

          // Heatmap grid with weekday labels on left
          Row(
            crossAxisAlignment: .start,
            children: [
              // Weekday labels (Mon, Wed, Fri) aligned to rows 1, 3, 5
              Padding(
                padding: EdgeInsets.only(top: 20.h, right: 8.w),
                child: Column(
                  children: List.generate(7, (row) {
                    final String text;
                    if (row == 1) {
                      text = 'Mon';
                    } else if (row == 3) {
                      text = 'Wed';
                    } else if (row == 5) {
                      text = 'Fri';
                    } else {
                      text = '';
                    }
                    return SizedBox(
                      height: cellSize + (row < 6 ? cellGap : 0),
                      child: Align(
                        alignment: .centerLeft,
                        child: Text(
                          text,
                          style: TextStyle(
                            fontSize: 10.sp,
                            color: labelColor,
                            fontWeight: .w500,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),

              // Scrollable week columns
              Expanded(
                child: SingleChildScrollView(
                  controller: _horizontalController,
                  scrollDirection: .horizontal,
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      // Month labels row
                      SizedBox(
                        height: 16.h,
                        width: _weeksToShow * colStep,
                        child: Stack(
                          children: List.generate(_weeksToShow, (week) {
                            final weekStart = startSunday.add(
                              Duration(days: week * 7),
                            );
                            final prevWeekStart = startSunday.add(
                              Duration(days: (week - 1) * 7),
                            );
                            final showMonth =
                                week == 0 ||
                                weekStart.month != prevWeekStart.month;
                            if (!showMonth) return const SizedBox.shrink();
                            return Positioned(
                              left: week * colStep,
                              top: 0,
                              child: Text(
                                _months[weekStart.month - 1],
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  color: labelColor,
                                  fontWeight: .w600,
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      verticalSpace(4),

                      // 7 rows x _weeksToShow columns
                      Row(
                        children: List.generate(_weeksToShow, (week) {
                          return Padding(
                            padding: .only(
                              right: week < _weeksToShow - 1 ? cellGap : 0,
                            ),
                            child: Column(
                              children: List.generate(7, (day) {
                                final cellDate = startSunday.add(
                                  Duration(days: week * 7 + day),
                                );
                                final isFuture = cellDate.isAfter(today);
                                final key = StreakDateHelper.toKey(cellDate);
                                final points = isFuture
                                    ? null
                                    : widget.stats.activityByDate[key];
                                final level = isFuture
                                    ? 0
                                    : _levelForPoints(points);

                                return Padding(
                                  padding: .only(bottom: day < 6 ? cellGap : 0),
                                  child: GestureDetector(
                                    onTap: isFuture
                                        ? null
                                        : () => _onCellTap(cellDate, points),
                                    child: Container(
                                      width: cellSize,
                                      height: cellSize,
                                      decoration: BoxDecoration(
                                        color: isFuture
                                            ? Colors.transparent
                                            : _colorForLevel(level, isDark),
                                        borderRadius: .circular(3.5.r),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          verticalSpace(14),

          // Legend: Less □ ▫ ▫ ▫ ■ More
          Row(
            mainAxisAlignment: .end,
            children: [
              Text(
                'Less',
                style: TextStyle(fontSize: 10.sp, color: labelColor),
              ),
              SizedBox(width: 6.w),
              for (int lvl = 0; lvl <= 4; lvl++) ...[
                Container(
                  width: 11.w,
                  height: 11.w,
                  decoration: BoxDecoration(
                    color: _colorForLevel(lvl, isDark),
                    borderRadius: .circular(2.5.r),
                  ),
                ),
                SizedBox(width: 3.w),
              ],
              SizedBox(width: 3.w),
              Text(
                'More',
                style: TextStyle(fontSize: 10.sp, color: labelColor),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatMetric extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;

  const _StatMetric({
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: 'BrunoAceSC',
            fontSize: 18.sp,
            fontWeight: .bold,
            color: AppColors.primaryColor,
          ),
        ),
        verticalSpace(2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.sp,
            fontWeight: .w500,
            color: isDark ? Colors.grey.shade400 : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
// 388
