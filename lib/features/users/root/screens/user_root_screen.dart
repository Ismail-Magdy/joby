import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_screenutil/flutter_screenutil.dart";
import "package:flutter_svg/svg.dart";
import "package:joby/core/di/dependency_injection.dart";
import "package:joby/core/widgets/exit_confirmation_wrapper.dart";
import "package:joby/features/users/robot/widgets/companion_stage.dart";
import "package:joby/features/users/home/presentation/screens/user_home_screen.dart";
import "package:joby/features/users/notification/services/local_notification_service.dart";
import "package:joby/features/users/points/presentation/screens/points_screen.dart";
import "package:joby/features/users/profile_views/manager/profile_views_cubit.dart";
import "package:joby/features/users/settings_users/presentation/screens/settings_users_screen.dart.dart";
import "package:joby/features/users/store/manager/store_cubit.dart";
import "package:joby/features/users/store/presentation/screens/store_screen.dart";
import "../../../../core/helpers/spacing.dart";
import "../../../../core/themes/app_colors.dart";

class UserRootScreen extends StatefulWidget {
  const UserRootScreen({super.key});

  @override
  State<UserRootScreen> createState() => _UserRootScreenState();
}

class _UserRootScreenState extends State<UserRootScreen> {
  int currentIndex = 0;

  @override
  void initState() {
    super.initState();
    getIt<LocalNotificationService>().syncUserNotifications(
      requestPermissionIfNeeded: true,
    );
    context.read<ProfileViewsCubit>().fetchViews();
  }

  void _onTabSelected(int index) {
    setState(() => currentIndex = index);
    if (index == 3) {
      context.read<ProfileViewsCubit>().markSettingsTabOpened();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ExitConfirmationWrapper(
      child: Scaffold(
        extendBody: true,
        //
        body: Stack(
          children: [
            IndexedStack(
              index: currentIndex,
              children: [
                const UserHomeScreen(),
                const PointsScreen(),
                BlocProvider(
                  create: (_) => getIt<StoreCubit>()..loadStore(),
                  child: const StoreScreen(),
                ),
                const SettingsUsersScreen(),
              ],
            ),
            const CompanionStage(),
          ],
        ),
        //
        bottomNavigationBar: Padding(
          padding: .only(left: 16.w, right: 16.w, bottom: 20.h),
          child: SafeArea(
            top: false,
            bottom: true,
            child: Container(
              height: 68.h,
              decoration: BoxDecoration(
                color: AppColors.primaryColor,
                borderRadius: .circular(40.r),
              ),
              //
              child: Row(
                mainAxisAlignment: .spaceAround,
                children: [
                  //
                  _navItem(
                    index: 0,
                    icon: "assets/svgs/profile.svg",
                    title: "Profile",
                  ),
                  //
                  _navItem(
                    index: 1,
                    icon: "assets/svgs/points.svg",
                    title: "Points",
                  ),
                  //
                  _navIconItem(
                    index: 2,
                    iconData: Icons.storefront_rounded,
                    title: "Store",
                  ),
                  //
                  ValueListenableBuilder<bool>(
                    valueListenable: context
                        .read<ProfileViewsCubit>()
                        .hasUnseenForSettingsTab,
                    builder: (context, hasUnseen, _) {
                      return _navItem(
                        index: 3,
                        icon: "assets/svgs/settings.svg",
                        title: "Settings",
                        showDot: hasUnseen,
                      );
                    },
                  ),
                  //
                ],
              ),
              //
            ),
          ),
        ),
        //
      ),
    );
  }

  Widget _navIconItem({
    required int index,
    required IconData iconData,
    required String title,
  }) {
    final isSelected = currentIndex == index;

    return GestureDetector(
      onTap: () => _onTabSelected(index),
      child: Column(
        mainAxisAlignment: .center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 50),
            curve: Curves.easeInOut,
            height: isSelected ? 38.h : 35.h,
            width: isSelected ? 38.w : 35.w,
            decoration: BoxDecoration(
              shape: .circle,
              color: isSelected
                  ? const Color(0xffB9E5E8).withValues(alpha: 0.4)
                  : Colors.transparent,
            ),
            child: Center(
              child: AnimatedScale(
                duration: const Duration(milliseconds: 50),
                scale: isSelected ? 1.1 : 1.0,
                child: Icon(iconData, size: 20.h, color: Colors.white),
              ),
            ),
          ),
          verticalSpace(isSelected ? 2 : 2.5),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: TextStyle(
              fontFamily: "BrunoAceSC",
              color: Colors.white,
              fontSize: isSelected ? 10.sp : 9.sp,
              fontWeight: isSelected ? .bold : .normal,
            ),
            child: Text(title),
          ),
        ],
      ),
    );
  }

  Widget _navItem({
    required int index,
    required String icon,
    required String title,
    bool showDot = false,
  }) {
    final isSelected = currentIndex == index;

    return GestureDetector(
      onTap: () => _onTabSelected(index),
      child: Column(
        mainAxisAlignment: .center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 50),
                curve: Curves.easeInOut,
                height: isSelected ? 38.h : 35.h,
                width: isSelected ? 38.w : 35.w,
                // Hover circle
                decoration: BoxDecoration(
                  shape: .circle,
                  color: isSelected
                      ? const Color(0xffB9E5E8).withValues(alpha: 0.4)
                      : Colors.transparent,
                ),
                // Icon
                child: Center(
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 50),
                    scale: isSelected ? 1.1 : 1.0,
                    child: SvgPicture.asset(
                      icon,
                      height: 20.h,
                      colorFilter: const .mode(Colors.white, .srcIn),
                    ),
                  ),
                ),
              ),
              if (showDot)
                Positioned(
                  top: 2.h,
                  right: 2.w,
                  child: Container(
                    width: 8.w,
                    height: 8.w,
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      shape: .circle,
                      border: .all(color: AppColors.primaryColor, width: 1.2),
                    ),
                  ),
                ),
            ],
          ),
          //
          verticalSpace(isSelected ? 2 : 2.5),
          //
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: TextStyle(
              fontFamily: "BrunoAceSC",
              color: Colors.white,
              fontSize: isSelected ? 11.sp : 10.sp,
              fontWeight: isSelected ? .bold : .normal,
            ),
            child: Text(title),
          ),
          //
        ],
      ),
    );
  }
}
