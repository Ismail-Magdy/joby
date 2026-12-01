import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:joby/core/helpers/job_suggestions.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/themes/app_colors.dart';
import 'package:joby/features/company/home/manager/company_home_cubit.dart';
import 'package:joby/features/company/home/manager/company_home_state.dart';

class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({super.key});

  static const Map<String, IconData> _categoryIcons = {
    "Software Engineering": Icons.code_rounded,
    "Data & Artificial Intelligence": Icons.psychology_rounded,
    "DevOps, Cloud & Infrastructure": Icons.cloud_outlined,
    "Cybersecurity": Icons.security_rounded,
    "Product & Project Management": Icons.assignment_turned_in_outlined,
    "Quality Assurance & Testing": Icons.bug_report_outlined,
    "Design & Creative": Icons.palette_outlined,
    "Marketing & Content": Icons.campaign_outlined,
    "Sales & Customer Success": Icons.support_agent_rounded,
    "Human Resources": Icons.groups_outlined,
    "Finance & Accounting": Icons.account_balance_outlined,
    "Engineering": Icons.precision_manufacturing_outlined,
    "Architecture & Interior Design": Icons.architecture_rounded,
    "Healthcare & Medical": Icons.medical_services_outlined,
    "Operations, Supply Chain & Logistics": Icons.local_shipping_outlined,
    "Education & Training": Icons.school_outlined,
    "Legal & Consulting": Icons.gavel_rounded,
  };

  List<String> _buildVisibleCategories(String selectedCategory) {
    final defaultFour = JobSuggestions.categories.take(4).toList();
    if (selectedCategory == 'All' || defaultFour.contains(selectedCategory)) {
      return ['All', ...defaultFour];
    }
    // Promote the selected category from 'More' right next to 'All'
    return ['All', selectedCategory, ...defaultFour.take(3)];
  }

  void _openAllCategoriesSheet(BuildContext context, String selectedCategory) {
    final cubit = context.read<CompanyHomeCubit>();
    final categories = JobSuggestions.categories;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: .vertical(top: .circular(24.r)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.72,
            ),
            child: Padding(
              padding: .fromLTRB(20.w, 12.h, 20.w, 20.h),
              child: Column(
                mainAxisSize: .min,
                children: [
                  // Drag handle
                  Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: .circular(10.r),
                    ),
                  ),
                  verticalSpace(16),
                  // Sheet header
                  Row(
                    mainAxisAlignment: .spaceBetween,
                    children: [
                      Text(
                        "All Categories",
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: .bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(sheetContext),
                        child: Icon(
                          Icons.close_rounded,
                          color: Colors.grey.shade500,
                          size: 22.sp,
                        ),
                      ),
                    ],
                  ),
                  verticalSpace(16),
                  // 2-column categories grid
                  Flexible(
                    child: GridView.builder(
                      shrinkWrap: true,
                      itemCount: categories.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10.w,
                        mainAxisSpacing: 10.h,
                        childAspectRatio: 2.35,
                      ),
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        final isSelected = category == selectedCategory;
                        final icon =
                            _categoryIcons[category] ?? Icons.work_outline;

                        return GestureDetector(
                          onTap: () {
                            Navigator.pop(sheetContext);
                            cubit.selectCategory(category);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: .symmetric(
                              horizontal: 12.w,
                              vertical: 8.h,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryColor
                                  : const Color(0xFFF8FAFC),
                              borderRadius: .circular(14.r),
                              border: .all(
                                color: isSelected
                                    ? AppColors.primaryColor
                                    : Colors.grey.shade200,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: AppColors.primaryColor
                                            .withValues(alpha: 0.22),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  icon,
                                  size: 20.sp,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.primaryColor,
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  child: Text(
                                    category,
                                    maxLines: 2,
                                    overflow: .ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: isSelected ? .bold : .w600,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CompanyHomeCubit, CompanyHomeState>(
      builder: (context, state) {
        final selectedCategory = state is CompanyHomeLoaded
            ? state.selectedCategory
            : context.read<CompanyHomeCubit>().selectedCategory;

        final visibleItems = _buildVisibleCategories(selectedCategory);
        final totalCount = visibleItems.length + 1; // +1 for 'More' chip

        return SizedBox(
          height: 40.h,
          child: ListView.separated(
            scrollDirection: .horizontal,
            padding: .symmetric(horizontal: 16.w),
            itemCount: totalCount,
            separatorBuilder: (_, _) => SizedBox(width: 8.w),
            itemBuilder: (context, index) {
              if (index == visibleItems.length) {
                return _MoreChip(
                  onTap: () =>
                      _openAllCategoriesSheet(context, selectedCategory),
                );
              }

              final category = visibleItems[index];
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

class _MoreChip extends StatelessWidget {
  final VoidCallback onTap;

  const _MoreChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: .symmetric(horizontal: 14.w),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFF3F5F8),
          borderRadius: .circular(20.r),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          mainAxisSize: .min,
          children: [
            Icon(
              Icons.grid_view_rounded,
              size: 15.sp,
              color: AppColors.primaryColor,
            ),
            SizedBox(width: 6.w),
            Text(
              "More",
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: .w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
