import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/themes/app_colors.dart';
import 'package:joby/core/widgets/profile_crown_icon.dart';

class HomeTotalPointsContainer extends StatelessWidget {
  const HomeTotalPointsContainer({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: .symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: AppColors.primaryColor.withValues(alpha: 0.05),
        borderRadius: .circular(20.r),
        border: .all(color: AppColors.primaryColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ProfileCrownIcon(size: 18.w),
          horizontalSpace(6),
          Text(
            text,
            style: TextStyle(
              fontSize: 15.sp,
              fontWeight: .bold,
              color: AppColors.primaryColor,
            ),
          ),
        ],
      ),
    );
  }
}
