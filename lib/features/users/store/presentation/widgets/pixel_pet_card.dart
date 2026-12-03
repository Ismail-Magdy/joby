import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:joby/core/helpers/spacing.dart';
import 'package:joby/core/themes/app_colors.dart';
import 'package:joby/features/users/robot/widgets/pixel_pet_painter.dart';
import 'package:joby/features/users/store/data/models/pixel_pet_model.dart';

class PixelPetCard extends StatelessWidget {
  final PixelPetModel pet;
  final bool isUnlocked;
  final bool isActive;
  final bool canAfford;
  final bool isBusy;
  final VoidCallback onBuyTap;
  final VoidCallback onEquipTap;

  const PixelPetCard({
    super.key,
    required this.pet,
    required this.isUnlocked,
    required this.isActive,
    required this.canAfford,
    required this.isBusy,
    required this.onBuyTap,
    required this.onEquipTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: .only(bottom: 12.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: .circular(18.r),
        border: .all(
          color: isActive ? AppColors.primaryColor : Colors.grey.shade200,
          width: isActive ? 1.5 : 1,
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
            padding: .all(8.w),
            decoration: BoxDecoration(
              color: pet.accentColor.withValues(alpha: 0.1),
              borderRadius: .circular(14.r),
            ),
            child: CustomPaint(
              painter: PixelPetPainter(type: pet.type, isExcited: isActive),
            ),
          ),
          horizontalSpace(14),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  pet.name,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: .bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                verticalSpace(4),
                Text(
                  isUnlocked ? "Unlocked" : "${pet.price} Points",
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: .w600,
                    color: isUnlocked
                        ? AppColors.success
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (!isUnlocked)
            ElevatedButton(
              onPressed: (canAfford && !isBusy) ? onBuyTap : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                disabledBackgroundColor: Colors.grey.shade200,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: .symmetric(horizontal: 14.w, vertical: 10.h),
                shape: RoundedRectangleBorder(borderRadius: .circular(12.r)),
              ),
              child: Text(
                "Unlock",
                style: TextStyle(fontSize: 12.sp, fontWeight: .bold),
              ),
            )
          else
            OutlinedButton(
              onPressed: isBusy ? null : onEquipTap,
              style: OutlinedButton.styleFrom(
                backgroundColor: isActive
                    ? AppColors.primaryColor.withValues(alpha: 0.1)
                    : Colors.white,
                side: BorderSide(
                  color: isActive
                      ? AppColors.primaryColor
                      : Colors.grey.shade300,
                ),
                padding: .symmetric(horizontal: 14.w, vertical: 10.h),
                shape: RoundedRectangleBorder(borderRadius: .circular(12.r)),
              ),
              child: Text(
                isActive ? "REMOVE" : "ADD",
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: .bold,
                  color: isActive
                      ? AppColors.primaryColor
                      : AppColors.textPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
