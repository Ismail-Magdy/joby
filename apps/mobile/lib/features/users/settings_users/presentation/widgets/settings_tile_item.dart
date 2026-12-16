import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/themes/app_colors.dart';

class SettingsTileItem extends StatelessWidget {
  final String icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const SettingsTileItem({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: .symmetric(horizontal: 16.w, vertical: 14.h),
        child: Row(
          children: [
            SvgPicture.asset(
              icon,
              colorFilter: .mode(AppColors.primaryColor, .srcIn),
              height: 23.h,
              width: 23.w,
            ),

            horizontalSpace(14),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    verticalSpace(2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            horizontalSpace(8),
            trailing ??
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 15.sp,
                  color: Colors.grey.shade400,
                ),
          ],
        ),
      ),
    );
  }
}
