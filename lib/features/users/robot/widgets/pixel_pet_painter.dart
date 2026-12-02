import 'package:flutter/material.dart';
import 'package:joby/features/users/store/data/models/pixel_pet_model.dart';

/// Custom-painted 8x8 pixel-art renderer for all 5 store pets.
class PixelPetPainter extends CustomPainter {
  final PixelPetType type;
  final bool isExcited;

  const PixelPetPainter({
    required this.type,
    this.isExcited = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final cellW = size.width / 8;
    final cellH = size.height / 8;

    void px(int col, int row, Color color) {
      canvas.drawRect(
        Rect.fromLTWH(col * cellW, row * cellH, cellW, cellH),
        Paint()..color = color,
      );
    }

    switch (type) {
      case PixelPetType.cat:
        _paintCat(px);
        break;
      case PixelPetType.puppy:
        _paintPuppy(px);
        break;
      case PixelPetType.owl:
        _paintOwl(px);
        break;
      case PixelPetType.fox:
        _paintFox(px);
        break;
      case PixelPetType.dragon:
        _paintDragon(px);
        break;
    }
  }

  void _paintCat(void Function(int, int, Color) px) {
    const orange = Color(0xFFF59E0B);
    const cream = Color(0xFFFEF3C7);
    const dark = Color(0xFF1E293B);
    const pink = Color(0xFFF472B6);
    // Ears
    px(1, 1, orange);
    px(6, 1, orange);
    // Head
    for (int r = 2; r <= 4; r++) {
      for (int c = 1; c <= 6; c++) {
        px(c, r, orange);
      }
    }
    // Eyes & nose
    px(2, 3, isExcited ? pink : dark);
    px(5, 3, isExcited ? pink : dark);
    px(3, 4, pink);
    px(4, 4, pink);
    // Body + belly
    for (int r = 5; r <= 6; r++) {
      for (int c = 2; c <= 5; c++) {
        px(c, r, (c == 3 || c == 4) ? cream : orange);
      }
    }
    // Tail & paws
    px(6, 5, orange);
    px(7, 4, orange);
    px(2, 7, dark);
    px(5, 7, dark);
  }

  void _paintPuppy(void Function(int, int, Color) px) {
    const brown = Color(0xFFB45309);
    const tan = Color(0xFFFDE68A);
    const dark = Color(0xFF1E293B);
    const tongue = Color(0xFFFB7185);
    // Floppy ears
    px(0, 2, brown);
    px(0, 3, brown);
    px(7, 2, brown);
    px(7, 3, brown);
    // Head
    for (int r = 1; r <= 4; r++) {
      for (int c = 1; c <= 6; c++) {
        px(c, r, (r >= 3 && c >= 2 && c <= 5) ? tan : brown);
      }
    }
    px(2, 2, dark);
    px(5, 2, dark);
    px(3, 3, dark);
    px(4, 3, dark);
    if (isExcited) px(4, 4, tongue);
    // Body & paws
    for (int r = 5; r <= 6; r++) {
      for (int c = 2; c <= 5; c++) {
        px(c, r, brown);
      }
    }
    px(1, 5, tan);
    px(2, 7, dark);
    px(5, 7, dark);
  }

  void _paintOwl(void Function(int, int, Color) px) {
    const purple = Color(0xFF7C3AED);
    const lavender = Color(0xFFDDD6FE);
    const gold = Color(0xFFFBBF24);
    const white = Colors.white;
    const dark = Color(0xFF1E293B);
    // Ear tufts
    px(1, 0, purple);
    px(6, 0, purple);
    // Body
    for (int r = 1; r <= 6; r++) {
      for (int c = 1; c <= 6; c++) {
        px(c, r, (r >= 4 && c >= 2 && c <= 5) ? lavender : purple);
      }
    }
    // Big eyes & beak
    px(2, 2, white);
    px(5, 2, white);
    px(2, 3, dark);
    px(5, 3, dark);
    px(3, 3, gold);
    px(4, 3, gold);
    // Feet
    px(2, 7, gold);
    px(5, 7, gold);
  }

  void _paintFox(void Function(int, int, Color) px) {
    const rust = Color(0xFFEA580C);
    const white = Colors.white;
    const dark = Color(0xFF1E293B);
    // Ears
    px(1, 0, dark);
    px(6, 0, dark);
    px(1, 1, rust);
    px(6, 1, rust);
    // Head
    for (int r = 2; r <= 4; r++) {
      for (int c = 1; c <= 6; c++) {
        px(c, r, (r == 4 && (c <= 2 || c >= 5)) ? white : rust);
      }
    }
    px(2, 3, dark);
    px(5, 3, dark);
    px(3, 4, dark);
    px(4, 4, dark);
    // Body & bushy tail
    for (int r = 5; r <= 6; r++) {
      for (int c = 2; c <= 5; c++) {
        px(c, r, rust);
      }
    }
    px(6, 5, rust);
    px(7, 4, white);
    px(2, 7, dark);
    px(5, 7, dark);
  }

  void _paintDragon(void Function(int, int, Color) px) {
    const emerald = Color(0xFF059669);
    const mint = Color(0xFF6EE7B7);
    const gold = Color(0xFFFBBF24);
    const flame = Color(0xFFEF4444);
    // Horns
    px(2, 0, gold);
    px(5, 0, gold);
    // Head
    for (int r = 1; r <= 3; r++) {
      for (int c = 2; c <= 5; c++) {
        px(c, r, emerald);
      }
    }
    px(3, 2, gold);
    px(5, 2, gold);
    if (isExcited) {
      px(6, 3, flame);
      px(7, 3, gold);
    }
    // Wings
    px(0, 4, mint);
    px(1, 3, mint);
    px(1, 4, mint);
    // Body
    for (int r = 4; r <= 6; r++) {
      for (int c = 2; c <= 5; c++) {
        px(c, r, (c == 3) ? mint : emerald);
      }
    }
    px(6, 6, emerald);
    px(2, 7, emerald);
    px(5, 7, emerald);
  }

  @override
  bool shouldRepaint(covariant PixelPetPainter oldDelegate) {
    return oldDelegate.type != type || oldDelegate.isExcited != isExcited;
  }
}
