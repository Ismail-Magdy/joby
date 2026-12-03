import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/themes/app_colors.dart';

class JobyBuddyToggleCard extends StatelessWidget {
  final bool isEnabled;
  final bool isBusy;
  final ValueChanged<bool> onChanged;

  const JobyBuddyToggleCard({
    super.key,
    required this.isEnabled,
    required this.isBusy,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: .only(bottom: 12.h),
      padding: .all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: .circular(18.r),
        border: .all(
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
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  "JOBY Buddy",
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: .bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                verticalSpace(4),
                Text(
                  isEnabled ? "Active Solo On Screen" : "Solo Robot Companion",
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: .w600,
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
