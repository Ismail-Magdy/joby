import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/themes/app_colors.dart';
import 'package:joby/core/widgets/app_skeletonizer.dart';
import 'package:joby/core/widgets/custom_feedback_dialog.dart';
import 'package:joby/core/widgets/error_screen.dart';
import 'package:joby/features/users/home/manager/user_home_cubit.dart';
import 'package:joby/features/users/store/data/models/pixel_pet_model.dart';
import 'package:joby/features/users/store/data/repos/store_repo.dart';
import 'package:joby/features/users/store/manager/store_cubit.dart';
import 'package:joby/features/users/store/manager/store_state.dart';
import 'package:joby/features/users/store/presentation/widgets/balance_pill.dart';
import 'package:joby/features/users/store/presentation/widgets/crown_redeem_card.dart';
import 'package:joby/features/users/store/presentation/widgets/pixel_pet_card.dart';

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
                      padding: .fromLTRB(
                        20.w,
                        MediaQuery.of(context).padding.top + 16.h,
                        20.w,
                        24.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryColor,
                        borderRadius: .vertical(bottom: .circular(28.r)),
                      ),
                      child: Column(
                        crossAxisAlignment: .start,
                        children: [
                          //
                          Text(
                            textAlign: .center,
                            "Rewards Store",
                            style: TextStyle(
                              fontFamily: "BrunoAceSC",
                              fontSize: 20.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          verticalSpace(16),
                          //
                          Row(
                            children: [
                              Expanded(
                                child: BalancePill(
                                  label: "Available Points",
                                  value: "${snapshot.totalPoints}",
                                ),
                              ),
                              horizontalSpace(12),
                              Expanded(
                                child: BalancePill(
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
                    padding: .fromLTRB(20.w, 20.h, 20.w, 120.h),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // Section 1: Redeem Profile Crowns
                        Text(
                          "Redeem Profile Crowns",
                          style: TextStyle(
                            fontSize: 17.sp,
                            fontWeight: .bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        verticalSpace(10),
                        CrownRedeemCard(
                          totalPoints: snapshot.totalPoints,
                          isBusy: isBusy,
                          onMintTap: () => context.read<StoreCubit>().mintCrown(
                            userHomeCubit: context.read<UserHomeCubit>(),
                          ),
                        ),
                        verticalSpace(26),

                        // Section 2: Pixel Pets Shop
                        Row(
                          mainAxisAlignment: .spaceBetween,
                          children: [
                            Text(
                              "Pixel Pets",
                              style: TextStyle(
                                fontSize: 17.sp,
                                fontWeight: .bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Container(
                              padding: .symmetric(
                                horizontal: 13.w,
                                vertical: 6.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryColor.withValues(
                                  alpha: 0.08,
                                ),
                                borderRadius: .circular(12.r),
                              ),
                              child: Text(
                                "Active  ${snapshot.activePets.length} Of 2",
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: .bold,
                                  color: AppColors.primaryColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        verticalSpace(12),
                        ...PixelPetModel.catalog.map((pet) {
                          final isUnlocked = snapshot.unlockedPets.contains(
                            pet.id,
                          );
                          final isActive = snapshot.activePets.contains(pet.id);
                          final canAfford = snapshot.totalPoints >= pet.price;

                          return PixelPetCard(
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
                                  userHomeCubit: context.read<UserHomeCubit>(),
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
