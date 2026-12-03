import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/themes/app_colors.dart';

class CrownRedeemCard extends StatelessWidget {
  final int totalPoints;
  final bool isBusy;
  final VoidCallback onMintTap;

  const CrownRedeemCard({
    super.key,
    required this.totalPoints,
    required this.isBusy,
    required this.onMintTap,
  });

  @override
  Widget build(BuildContext context) {
    final canMint = totalPoints >= 100 && !isBusy;

    return Container(
      padding: .all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: .circular(20.r),
        border: .all(color: Colors.grey.shade200),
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
              color: Colors.grey.shade200,
              borderRadius: .circular(16.r),
            ),
            child: Center(
              child: SvgPicture.asset(
                "assets/svgs/profile_crown.svg",
                colorFilter: .mode(AppColors.primaryColor, .srcIn),
                height: 32.h,
                width: 32.w,
              ),
            ),
          ),
          horizontalSpace(14),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  "Mint One Profile Crown",
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: .bold,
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
              padding: .symmetric(horizontal: 14.w, vertical: 10.h),
              shape: RoundedRectangleBorder(borderRadius: .circular(12.r)),
            ),
            child: Text(
              "100 Pts",
              style: TextStyle(fontSize: 12.sp, fontWeight: .bold),
            ),
          ),
        ],
      ),
    );
  }
}
