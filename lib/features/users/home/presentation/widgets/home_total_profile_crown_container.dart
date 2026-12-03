import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/themes/app_colors.dart';

class HomeTotalProfileCrownContainer extends StatelessWidget {
  const HomeTotalProfileCrownContainer({super.key, required this.text});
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
        mainAxisSize: .min,
        children: [
          SvgPicture.asset(
            "assets/svgs/profile_crown.svg",
            width: 18.w,
            height: 18.h,
            colorFilter: .mode(AppColors.primaryColor, .srcIn),
          ),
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
