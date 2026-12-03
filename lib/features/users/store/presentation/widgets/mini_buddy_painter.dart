import 'package:flutter/material.dart';

class MiniBuddyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final cw = size.width / 8;
    final ch = size.height / 10;

    void px(int c, int r, Color color) {
      canvas.drawRect(
        Rect.fromLTWH(c * cw, r * ch, cw, ch),
        Paint()..color = color,
      );
    }

    const darkNavy = Color(0xFF0A2540);
    const mediumBlue = Color(0xFF1565C0);
    const brightBlue = Color(0xFF1E88E5);
    const lightCyan = Color(0xFF4FC3F7);
    const gold = Color(0xFFFFD54F);

    for (int r = 4; r <= 8; r++) {
      for (int c = 2; c <= 5; c++) {
        px(c, r, mediumBlue);
      }
    }
    for (int c = 2; c <= 5; c++) {
      px(c, 1, brightBlue);
      px(c, 2, brightBlue);
      px(c, 3, brightBlue);
    }
    px(3, 0, lightCyan);
    px(4, 0, lightCyan);
    px(3, 2, Colors.white);
    px(4, 2, Colors.white);
    px(3, 3, gold);
    px(4, 3, gold);
    px(1, 5, brightBlue);
    px(6, 5, brightBlue);
    px(2, 9, darkNavy);
    px(5, 9, darkNavy);
    px(0, 7, gold);
    px(1, 7, gold);
    px(0, 8, gold);
    px(1, 8, gold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
