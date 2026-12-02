import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/themes/app_colors.dart';
import 'package:joby/core/widgets/app_skeletonizer.dart';
import 'package:joby/core/widgets/custom_feedback_dialog.dart';
import 'package:joby/core/widgets/error_screen.dart';
import 'package:joby/core/widgets/profile_crown_icon.dart';
import 'package:joby/features/users/home/manager/user_home_cubit.dart';
import 'package:joby/features/users/robot/widgets/pixel_pet_painter.dart';
import 'package:joby/features/users/store/data/models/pixel_pet_model.dart';
import 'package:joby/features/users/store/data/repos/store_repo.dart';
import 'package:joby/features/users/store/manager/store_cubit.dart';
import 'package:joby/features/users/store/manager/store_state.dart';

class StoreScreen extends StatelessWidget {
  const StoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: BlocConsumer<StoreCubit, StoreState>(
        listener: (context, state) {
          if (state is StoreLoaded && state.actionMessage != null) {
            if (state.isError) {
              CustomFeedbackDialog.showWarning(
                context,
                title: "Notice",
                message: state.actionMessage!,
              );
            } else {
              CustomFeedbackDialog.showSuccess(
                context,
                title: "Success",
                message: state.actionMessage!,
              );
            }
          }
        },
        builder: (context, state) {
          if (state is StoreError) {
            return ErrorScreen();
          }

          final isLoading = state is StoreLoading || state is StoreInitial;
          final snapshot = state is StoreLoaded
              ? state.snapshot
              : const StoreSnapshot(
                  totalPoints: 1200,
                  profileCrowns: 4,
                  unlockedPets: [],
                  activePets: [],
                );
          final isBusy = state is StoreLoaded && state.isActionBusy;

          return AppSkeletonizer(
            enabled: isLoading,
            child: RefreshIndicator(
              backgroundColor: Colors.white,
              color: AppColors.primaryColor,
              onRefresh: () => context.read<StoreCubit>().loadStore(),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // Header
                  SliverToBoxAdapter(
                    child: Container(
                      padding: EdgeInsets.fromLTRB(
                        20.w,
                        MediaQuery.of(context).padding.top + 16.h,
                        20.w,
                        24.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryColor,
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(28.r),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Rewards Store",
                            style: TextStyle(
                              fontFamily: "BrunoAceSC",
                              fontSize: 20.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          verticalSpace(16),
                          Row(
                            children: [
                              Expanded(
                                child: _BalancePill(
                                  icon: Icon(
                                    Icons.stars_rounded,
                                    color: const Color(0xFFFFD54F),
                                    size: 20.sp,
                                  ),
                                  label: "Available Points",
                                  value: "${snapshot.totalPoints}",
                                ),
                              ),
                              horizontalSpace(12),
                              Expanded(
                                child: _BalancePill(
                                  icon: ProfileCrownIcon(size: 20.w),
                                  label: "Profile Crowns",
                                  value: "${snapshot.profileCrowns}",
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Body
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 120.h),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // Section 1: Redeem Profile Crowns
                        Text(
                          "Redeem Profile Crowns",
                          style: TextStyle(
                            fontSize: 17.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        verticalSpace(10),
                        _CrownRedeemCard(
                          totalPoints: snapshot.totalPoints,
                          isBusy: isBusy,
                          onMintTap: () => context.read<StoreCubit>().mintCrown(
                                userHomeCubit: context.read<UserHomeCubit>(),
                              ),
                        ),
                        verticalSpace(26),

                        // Section 2: Pixel Pets Shop
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Pixel Pets",
                              style: TextStyle(
                                fontSize: 17.sp,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 4.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryColor
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Text(
                                "Active ${snapshot.activePets.length}/2",
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        verticalSpace(12),
                        ...PixelPetModel.catalog.map((pet) {
                          final isUnlocked =
                              snapshot.unlockedPets.contains(pet.id);
                          final isActive =
                              snapshot.activePets.contains(pet.id);
                          final canAfford = snapshot.totalPoints >= pet.price;

                          return _PixelPetCard(
                            pet: pet,
                            isUnlocked: isUnlocked,
                            isActive: isActive,
                            canAfford: canAfford,
                            isBusy: isBusy,
                            onBuyTap: () => context.read<StoreCubit>().buyPet(
                                  pet,
                                  userHomeCubit: context.read<UserHomeCubit>(),
                                ),
                            onEquipTap: () =>
                                context.read<StoreCubit>().toggleEquipPet(
                                      pet,
                                      userHomeCubit:
                                          context.read<UserHomeCubit>(),
                                    ),
                          );
                        }),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BalancePill extends StatelessWidget {
  final Widget icon;
  final String label;
  final String value;

  const _BalancePill({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          icon,
          horizontalSpace(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: "BrunoAceSC",
                    fontSize: 17.sp,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CrownRedeemCard extends StatelessWidget {
  final int totalPoints;
  final bool isBusy;
  final VoidCallback onMintTap;

  const _CrownRedeemCard({
    required this.totalPoints,
    required this.isBusy,
    required this.onMintTap,
  });

  @override
  Widget build(BuildContext context) {
    final canMint = totalPoints >= 100 && !isBusy;

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54.w,
            height: 54.w,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Center(child: ProfileCrownIcon(size: 32.w)),
          ),
          horizontalSpace(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Mint 1 Profile Crown",
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                verticalSpace(4),
                Text(
                  "Boost your company ranking for 100 Points",
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          horizontalSpace(10),
          ElevatedButton(
            onPressed: canMint ? onMintTap : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryColor,
              disabledBackgroundColor: Colors.grey.shade200,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            child: Text(
              "100 Pts",
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PixelPetCard extends StatelessWidget {
  final PixelPetModel pet;
  final bool isUnlocked;
  final bool isActive;
  final bool canAfford;
  final bool isBusy;
  final VoidCallback onBuyTap;
  final VoidCallback onEquipTap;

  const _PixelPetCard({
    required this.pet,
    required this.isUnlocked,
    required this.isActive,
    required this.canAfford,
    required this.isBusy,
    required this.onBuyTap,
    required this.onEquipTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: isActive ? AppColors.primaryColor : Colors.grey.shade200,
          width: isActive ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56.w,
            height: 56.w,
            padding: EdgeInsets.all(8.w),
            decoration: BoxDecoration(
              color: pet.accentColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: CustomPaint(
              painter: PixelPetPainter(type: pet.type, isExcited: isActive),
            ),
          ),
          horizontalSpace(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pet.name,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                verticalSpace(4),
                Text(
                  isUnlocked ? "Unlocked Companion" : "${pet.price} Points",
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: isUnlocked
                        ? AppColors.success
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (!isUnlocked)
            ElevatedButton(
              onPressed: (canAfford && !isBusy) ? onBuyTap : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                disabledBackgroundColor: Colors.grey.shade200,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: Text(
                "Unlock",
                style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.bold),
              ),
            )
          else
            OutlinedButton(
              onPressed: isBusy ? null : onEquipTap,
              style: OutlinedButton.styleFrom(
                backgroundColor: isActive
                    ? AppColors.primaryColor.withValues(alpha: 0.1)
                    : Colors.white,
                side: BorderSide(
                  color: isActive
                      ? AppColors.primaryColor
                      : Colors.grey.shade300,
                ),
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: Text(
                isActive ? "Equipped" : "Equip",
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.bold,
                  color: isActive
                      ? AppColors.primaryColor
                      : AppColors.textPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
