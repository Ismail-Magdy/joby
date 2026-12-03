import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:joby/core/helpers/spacing.dart';

class BalancePill extends StatelessWidget {
  final String label;
  final String value;

  const BalancePill({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: .symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: .circular(16.r),
        border: .all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          horizontalSpace(10),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Align(
                  alignment: .center,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: Colors.white,
                      fontWeight: .w500,
                    ),
                  ),
                ),
                //
                Align(
                  alignment: .center,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontFamily: "BrunoAceSC",
                      fontSize: 17.sp,
                      color: Colors.white,
                      fontWeight: .bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
