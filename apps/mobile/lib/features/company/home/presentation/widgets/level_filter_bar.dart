import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:joby/core/themes/app_colors.dart';
import 'package:joby/features/company/home/manager/company_home_cubit.dart';
import 'package:joby/features/company/home/manager/company_home_state.dart';

/// Compact horizontal Experience Level sub-filter bar (`All Levels` + levels).
class LevelFilterBar extends StatelessWidget {
  const LevelFilterBar({super.key});

  static const List<String> _levels = [
    'All Levels',
    'Junior',
    'Mid Level',
    'Senior',
    'Lead',
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CompanyHomeCubit, CompanyHomeState>(
      builder: (context, state) {
        final selectedLevel = state is CompanyHomeLoaded
            ? state.selectedLevel
            : context.read<CompanyHomeCubit>().selectedLevel;

        return SizedBox(
          height: 34.h,
          child: ListView.separated(
            scrollDirection: .horizontal,
            padding: .symmetric(horizontal: 16.w),
            itemCount: _levels.length,
            separatorBuilder: (_, _) => SizedBox(width: 8.w),
            itemBuilder: (context, index) {
              final level = _levels[index];
              final isSelected = level == selectedLevel;

              return GestureDetector(
                onTap: () =>
                    context.read<CompanyHomeCubit>().selectLevel(level),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeInOut,
                  padding: .symmetric(horizontal: 14.w),
                  alignment: .center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryColor.withValues(alpha: 0.12)
                        : Colors.white,
                    borderRadius: .circular(16.r),
                    border: .all(
                      color: isSelected
                          ? AppColors.primaryColor
                          : Colors.grey.shade200,
                    ),
                  ),
                  child: Text(
                    level,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: isSelected ? .bold : .w500,
                      color: isSelected
                          ? AppColors.primaryColor
                          : const Color(0xFF475569),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
