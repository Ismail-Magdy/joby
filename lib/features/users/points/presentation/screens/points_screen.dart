import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:ionicons/ionicons.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/themes/app_colors.dart';
import 'package:joby/core/widgets/app_skeletonizer.dart';
import 'package:joby/features/users/streak/data/models/daily_activity_model.dart';
import 'package:joby/features/users/streak/manager/streak_cubit.dart';
import 'package:joby/features/users/streak/manager/streak_state.dart';
import 'package:joby/features/users/streak/presentation/widgets/streak_heatmap_card.dart';
import 'package:joby/features/users/home/manager/user_home_cubit.dart';
import 'package:joby/features/users/home/manager/user_home_state.dart';
import '../widgets/points_benefit_card.dart';

class PointsScreen extends StatefulWidget {
  const PointsScreen({super.key});

  @override
  State<PointsScreen> createState() => _PointsScreenState();
}

class _PointsScreenState extends State<PointsScreen> {
  final GlobalKey _heatmapKey = GlobalKey();

  void _scrollToHeatmap() {
    final ctx = _heatmapKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<UserHomeCubit, UserHomeState>(
      builder: (context, state) {
        int points = 0;
        if (state is UserHomeSuccess) {
          points = state.userInfo.totalPoints;
        }
        return Scaffold(
          backgroundColor: Colors.grey.shade50,
          body: CustomScrollView(
            slivers: [
              //
              SliverAppBar(
                automaticallyImplyLeading: false,
                expandedHeight: 225.h,
                pinned: true,
                elevation: 0,
                backgroundColor: AppColors.primaryColor,
                shape: RoundedRectangleBorder(
                  borderRadius: .vertical(bottom: .circular(30.r)),
                ),
                flexibleSpace: LayoutBuilder(
                  builder: (context, constraints) {
                    final top = constraints.biggest.height;
                    final safeAreaTop = MediaQuery.of(context).padding.top;
                    final collapsedHeight = kToolbarHeight + safeAreaTop;
                    final isCollapsed = top <= collapsedHeight + 20;
                    //
                    return FlexibleSpaceBar(
                      titlePadding: .only(
                        left: 20.w,
                        right: 20.w,
                        bottom: 15.h,
                      ),
                      // Scroll Screen
                      title: AnimatedOpacity(
                        duration: const Duration(milliseconds: 200),
                        opacity: isCollapsed ? 1.0 : 0.0,
                        child: Row(
                          mainAxisAlignment: .spaceBetween,
                          crossAxisAlignment: .end,
                          children: [
                            //
                            Text(
                              "Your Total Points",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15.sp,
                                fontWeight: .bold,
                                fontFamily: "BrunoAceSC",
                              ),
                            ),
                            //
                            Text(
                              "$points",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20.sp,
                                fontWeight: FontWeight.bold,
                                fontFamily: "BrunoAceSC",
                              ),
                            ),
                            //
                          ],
                        ),
                      ),
                      //
                      background: Container(
                        decoration: BoxDecoration(
                          borderRadius: .vertical(bottom: .circular(40.r)),
                          //
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primaryColor,
                              AppColors.primaryColor.withValues(alpha: 0.8),
                            ],
                            begin: .topLeft,
                            end: .bottomRight,
                          ),
                          //
                        ),
                        // Normal Screen
                        child: SafeArea(
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 200),
                            opacity: isCollapsed ? 0.0 : 1.0,
                            child: Column(
                              mainAxisAlignment: .center,
                              children: [
                                //
                                Text(
                                  "Your Total Points",
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 20.sp,
                                    fontWeight: .w500,
                                    fontFamily: "BrunoAceSC",
                                  ),
                                ),
                                //
                                verticalSpace(10),
                                //
                                // Animated Counter
                                TweenAnimationBuilder<int>(
                                  tween: IntTween(begin: 0, end: points),
                                  duration: const Duration(seconds: 2),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, value, child) {
                                    // Points Number & Icon
                                    return Row(
                                      mainAxisAlignment: .center,
                                      children: [
                                        //
                                        SvgPicture.asset(
                                          "assets/svgs/points_count.svg",
                                          colorFilter: .mode(
                                            Colors.white,
                                            .srcIn,
                                          ),
                                          height: 35.h,
                                        ),
                                        //
                                        horizontalSpace(10),
                                        //
                                        Text(
                                          "$value",
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 60.sp,
                                            fontWeight: .bold,
                                            fontFamily: "BrunoAceSC",
                                          ),
                                        ),
                                        //
                                      ],
                                    );
                                    //
                                  },
                                ),
                                //
                                verticalSpace(12),
                                //
                                Wrap(
                                  alignment: .center,
                                  spacing: 8.w,
                                  runSpacing: 8.h,
                                  children: [
                                    Container(
                                      padding: .symmetric(
                                        horizontal: 16.w,
                                        vertical: 6.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                        borderRadius: .circular(20.r),
                                      ),
                                      child: Text(
                                        "Keep Checking in To Level Up",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 13.sp,
                                        ),
                                      ),
                                    ),
                                    BlocBuilder<StreakCubit, StreakState>(
                                      builder: (context, streakState) {
                                        final streakDays =
                                            streakState is StreakLoaded
                                            ? streakState.stats.currentStreak
                                            : 0;
                                        return GestureDetector(
                                          onTap: _scrollToHeatmap,
                                          child: Container(
                                            padding: .symmetric(
                                              horizontal: 12.w,
                                              vertical: 6.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: .circular(20.r),
                                            ),
                                            child: Text(
                                              streakDays == 1
                                                  ? "1 day"
                                                  : "$streakDays days",
                                              style: TextStyle(
                                                color: AppColors.primaryColor,
                                                fontSize: 12.5.sp,
                                                fontWeight: .bold,
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                                //
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                    //
                  },
                ),
              ),
              //
              SliverPadding(
                padding: .all(24.r),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Title
                    Text(
                      "Why Collect Points?",
                      style: TextStyle(
                        fontSize: 20.sp,
                        fontWeight: .bold,
                        color: Colors.black87,
                        fontFamily: "BrunoAceSC",
                      ),
                    ),
                    //
                    verticalSpace(20),
                    //
                    const PointsBenefitCard(
                      title: "Daily Mini Games",
                      description:
                          "Play All 4 Daily Mini Games For Bonus Points. Resets Every Night At 12:00 AM",
                      icon: Ionicons.gameControllerOutline,
                    ),
                    //
                    const PointsBenefitCard(
                      title: "Daily Check In Streak",
                      description:
                          "Open The App Daily To Collect 10 Points And Maintain Your Active Streak",
                      icon: Ionicons.calendarOutline,
                    ),
                    //
                    const PointsBenefitCard(
                      title: "Mint Profile Crowns",
                      description:
                          "Spend 100 Points In The Store To Mint 1 Profile Crown And Rank Higher In Company Discovery",
                      icon: Ionicons.trophyOutline,
                    ),
                    //
                    const PointsBenefitCard(
                      title: "Unlock Pixel Pets",
                      description:
                          "Redeem 1,000 To 3,000 Points For Interactive Pixel Companions That Roam And Chat On Screen",
                      icon: Ionicons.sparklesOutline,
                    ),
                    //
                    verticalSpace(24),
                    //
                    Text(
                      "Activity Streak",
                      style: TextStyle(
                        fontSize: 20.sp,
                        fontWeight: .bold,
                        color: Colors.black87,
                        fontFamily: "BrunoAceSC",
                      ),
                    ),
                    //
                    verticalSpace(14),
                    //
                    Container(
                      key: _heatmapKey,
                      child: BlocBuilder<StreakCubit, StreakState>(
                        builder: (context, streakState) {
                          final isLoading =
                              streakState is StreakLoading ||
                              streakState is StreakInitial;
                          final stats = streakState is StreakLoaded
                              ? streakState.stats
                              : const StreakStats();

                          return AppSkeletonizer(
                            enabled: isLoading,
                            child: StreakHeatmapCard(stats: stats),
                          );
                        },
                      ),
                    ),
                    //
                    verticalSpace(90),
                    //
                  ]),
                ),
              ),
              //
            ],
          ),
        );
      },
    );
  }
}
