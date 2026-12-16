import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:joby/core/themes/app_colors.dart';
import 'package:joby/core/widgets/app_skeletonizer.dart';
import 'package:joby/core/widgets/error_screen.dart';
import 'package:joby/features/company/home/manager/company_home_cubit.dart';
import 'package:joby/features/company/home/manager/company_home_state.dart';
import 'package:joby/features/company/home/presentation/components/seeker_card.dart';
import 'package:joby/features/users/user_info/data/models/user_info_model.dart';
import 'package:lottie/lottie.dart';

class BottomSectionCompanyHome extends StatefulWidget {
  const BottomSectionCompanyHome({super.key});

  @override
  State<BottomSectionCompanyHome> createState() =>
      _BottomSectionCompanyHomeState();
}

class _BottomSectionCompanyHomeState extends State<BottomSectionCompanyHome> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  String _emptySubtitle(String category, String level) {
    final hasCategory = category != 'All';
    final hasLevel = level != 'All Levels';
    if (hasCategory && hasLevel) {
      return "No $level Candidates Found in $category Now";
    }
    if (hasLevel) {
      return "No $level Candidates Found Now";
    }
    if (hasCategory) {
      return "No Job Seekers Found Under $category Now";
    }
    return "No Job Seekers Available Now";
  }

  ///
  void _onScroll() {
    const threshold = 200.0;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;

    if (currentScroll >= maxScroll - threshold) {
      context.read<CompanyHomeCubit>().fetchNextPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: BlocBuilder<CompanyHomeCubit, CompanyHomeState>(
        builder: (context, state) {
          if (state is CompanyHomeLoading || state is CompanyHomeInitial) {
            // Display skeleton loaders while data is being fetched
            final dummySeeker = UserInfoModel(
              id: "1",
              name: "Skeleton Name Loading",
              jobCategory: "Programming",
              jobTitle: "Software Engineer",
              level: "Senior",
              typeOfWork: "Full-time",
              whatsapp: "123456789",
              locationName: "Cairo, Egypt",
              latitude: 0,
              longitude: 0,
              totalPoints: 100,
            );
            //
            return AppSkeletonizer(
              enabled: true,
              child: ListView.builder(
                padding: .only(
                  top: 24.h,
                  left: 24.w,
                  right: 24.w,
                  bottom: 24.h,
                ),
                itemCount: 4,
                itemBuilder: (context, index) {
                  return SeekerCard(seeker: dummySeeker, isSaved: false);
                },
              ),
            );
            //
          } else if (state is CompanyHomeError) {
            return ErrorScreen();
          }
          //
          // Loaded State
          else if (state is CompanyHomeLoaded) {
            if (state.seekers.isEmpty) {
              return RefreshIndicator(
                backgroundColor: Colors.white,
                color: AppColors.primaryColor,
                onRefresh: () =>
                    context.read<CompanyHomeCubit>().fetchSeekers(),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Center(
                          child: Padding(
                            padding: .symmetric(horizontal: 32.w),
                            child: Column(
                              mainAxisAlignment: .center,
                              children: [
                                Lottie.asset(
                                  "assets/lotties/no_data.json",
                                  width: 200.w,
                                  height: 200.h,
                                  fit: .contain,
                                  repeat: true,
                                ),
                                Text(
                                  "No Candidates Yet",
                                  textAlign: .center,
                                  style: TextStyle(
                                    fontSize: 18.sp,
                                    fontWeight: .bold,
                                    color: const Color(0xFF1E293B),
                                  ),
                                ),
                                SizedBox(height: 6.h),
                                Text(
                                  _emptySubtitle(
                                    state.selectedCategory,
                                    state.selectedLevel,
                                  ),
                                  textAlign: .center,
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            }
            //
            final itemCount =
                state.seekers.length + (state.isLoadingMore ? 1 : 0);

            return RefreshIndicator(
              backgroundColor: Colors.white,
              color: AppColors.primaryColor,
              onRefresh: () => context.read<CompanyHomeCubit>().fetchSeekers(),
              child: ListView.builder(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: .only(
                  top: 16.h,
                  left: 24.w,
                  right: 24.w,
                  bottom: 120.h,
                ),
                itemCount: itemCount,
                itemBuilder: (context, index) {
                  if (index >= state.seekers.length) {
                    return Padding(
                      padding: .symmetric(vertical: 16.h),
                      child: const Center(child: CupertinoActivityIndicator()),
                    );
                  }

                  final seeker = state.seekers[index];
                  final isSaved = state.savedSeekerIds.contains(seeker.id);
                  return SeekerCard(
                    key: ValueKey(seeker.id),
                    seeker: seeker,
                    isSaved: isSaved,
                  );
                },
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}
