import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:joby/core/helpers/job_suggestions.dart';
import 'package:joby/core/themes/app_colors.dart';
import 'package:joby/features/company/home/manager/company_home_cubit.dart';
import 'package:joby/features/company/home/manager/company_home_state.dart';

class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({super.key});

  static final List<String> _items = ['All', ...JobSuggestions.categories];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CompanyHomeCubit, CompanyHomeState>(
      builder: (context, state) {
        final selectedCategory = state is CompanyHomeLoaded
            ? state.selectedCategory
            : context.read<CompanyHomeCubit>().selectedCategory;

        return SizedBox(
          height: 40.h,
          child: ListView.separated(
            scrollDirection: .horizontal,
            padding: .symmetric(horizontal: 16.w),
            itemCount: _items.length,
            separatorBuilder: (_, _) => SizedBox(width: 8.w),
            itemBuilder: (context, index) {
              final category = _items[index];
              final isSelected = category == selectedCategory;
              return GestureDetector(
                onTap: () =>
                    context.read<CompanyHomeCubit>().selectCategory(category),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  padding: .symmetric(horizontal: 16.w),
                  alignment: .center,
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primaryColor : Colors.white,
                    borderRadius: .circular(20.r),
                    border: isSelected
                        ? null
                        : .all(color: Colors.grey.shade200),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: AppColors.primaryColor.withValues(
                                alpha: 0.25,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    category,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: isSelected ? .bold : .w500,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF334155),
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
