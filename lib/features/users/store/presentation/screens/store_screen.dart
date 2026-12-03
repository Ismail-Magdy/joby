import 'package:confetti/confetti.dart';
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

class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key});

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  late final ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 2),
    );
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: Colors.grey.shade50,
          body: BlocConsumer<StoreCubit, StoreState>(
            listener: (context, state) {
              if (state is StoreLoaded) {
                if (state.isError && state.actionMessage != null) {
                  CustomFeedbackDialog.showWarning(
                    context,
                    title: "Notice",
                    message: state.actionMessage!,
                  );
                } else if (state.shouldCelebrate) {
                  _confettiController.play();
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
                      isBuddyEnabled: true,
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
                              onMintTap: () =>
                                  context.read<StoreCubit>().mintCrown(
                                        userHomeCubit:
                                            context.read<UserHomeCubit>(),
                                      ),
                            ),
                            verticalSpace(26),

                            // Section 2: Screen Companions & Pixel Pets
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
                            verticalSpace(6),
                            Text(
                              "Activate either JOBY Buddy solo OR up to 2 Pixel Pets together.",
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            verticalSpace(12),

                            // JOBY Buddy Toggle Card
                            _JobyBuddyToggleCard(
                              isEnabled: snapshot.isBuddyEnabled,
                              isBusy: isBusy,
                              onChanged: (val) =>
                                  context.read<StoreCubit>().toggleBuddy(
                                        val,
                                        userHomeCubit:
                                            context.read<UserHomeCubit>(),
                                      ),
                            ),

                            ...PixelPetModel.catalog.map((pet) {
                              final isUnlocked =
                                  snapshot.unlockedPets.contains(pet.id);
                              final isActive =
                                  snapshot.activePets.contains(pet.id);
                              final canAfford =
                                  snapshot.totalPoints >= pet.price;

                              return PixelPetCard(
                                pet: pet,
                                isUnlocked: isUnlocked,
                                isActive: isActive,
                                canAfford: canAfford,
                                isBusy: isBusy,
                                onBuyTap: () =>
                                    context.read<StoreCubit>().buyPet(
                                          pet,
                                          userHomeCubit:
                                              context.read<UserHomeCubit>(),
                                        ),
                                onEquipTap: () => context
                                    .read<StoreCubit>()
                                    .toggleEquipPet(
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
        ),

        // Full-Screen Multi-Color Confetti Celebration Overlay
        Positioned.fill(
          child: IgnorePointer(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confettiController,
                blastDirectionality: BlastDirectionality.explosive,
                shouldLoop: false,
                emissionFrequency: 0.08,
                numberOfParticles: 28,
                gravity: 0.25,
                colors: const [
                  AppColors.primaryColor,
                  Colors.amber,
                  Colors.pinkAccent,
                  Colors.greenAccent,
                  Colors.purpleAccent,
                  Colors.orangeAccent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _JobyBuddyToggleCard extends StatelessWidget {
  final bool isEnabled;
  final bool isBusy;
  final ValueChanged<bool> onChanged;

  const _JobyBuddyToggleCard({
    required this.isEnabled,
    required this.isBusy,
    required this.onChanged,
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
          color: isEnabled ? AppColors.primaryColor : Colors.grey.shade200,
          width: isEnabled ? 1.5 : 1,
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
            decoration: BoxDecoration(
              color: AppColors.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Icon(
              Icons.smart_toy_rounded,
              color: AppColors.primaryColor,
              size: 28.sp,
            ),
          ),
          horizontalSpace(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "JOBY Buddy",
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                verticalSpace(4),
                Text(
                  isEnabled ? "Active Solo On Screen" : "Solo Robot Companion",
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: isEnabled
                        ? AppColors.success
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: isEnabled,
            activeTrackColor: AppColors.primaryColor,
            onChanged: isBusy ? null : onChanged,
          ),
        ],
      ),
    );
  }
}
