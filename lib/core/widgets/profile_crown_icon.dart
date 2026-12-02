import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ProfileCrownIcon extends StatelessWidget {
  final double? size;

  const ProfileCrownIcon({super.key, this.size});

  @override
  Widget build(BuildContext context) {
    final resolvedSize = size ?? 20.w;
    return SizedBox(
      width: resolvedSize,
      height: resolvedSize,
      child: CustomPaint(painter: _ProfileCrownPainter()),
    );
  }
}

class _ProfileCrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final w = size.width;
    final h = size.height;

    final bodyPath = Path()
      ..moveTo(w * 0.10, h * 0.72)
      ..lineTo(w * 0.06, h * 0.28)
      ..lineTo(w * 0.30, h * 0.48)
      ..lineTo(w * 0.50, h * 0.16)
      ..lineTo(w * 0.70, h * 0.48)
      ..lineTo(w * 0.94, h * 0.28)
      ..lineTo(w * 0.90, h * 0.72)
      ..close();

    final goldGradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFE082), Color(0xFFFFC107), Color(0xFFF59E0B)],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    final fillPaint = Paint()
      ..shader = goldGradient
      ..style = PaintingStyle.fill;

    final outlinePaint = Paint()
      ..color = const Color(0xFFB45309)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(bodyPath, fillPaint);
    canvas.drawPath(bodyPath, outlinePaint);

    // Base band
    final bandRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.10, h * 0.74, w * 0.80, h * 0.14),
      Radius.circular(w * 0.05),
    );
    canvas.drawRRect(bandRect, Paint()..color = const Color(0xFFD97706));
    canvas.drawRRect(bandRect, outlinePaint);

    // Crown tip pearls
    final pearlPaint = Paint()..color = const Color(0xFFFFF8E1);
    canvas.drawCircle(Offset(w * 0.06, h * 0.26), w * 0.06, pearlPaint);
    canvas.drawCircle(Offset(w * 0.50, h * 0.14), w * 0.075, pearlPaint);
    canvas.drawCircle(Offset(w * 0.94, h * 0.26), w * 0.06, pearlPaint);

    // Center jewel highlight
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.56),
      w * 0.07,
      Paint()..color = const Color(0xFF38BDF8),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
