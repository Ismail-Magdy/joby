import 'package:flutter/material.dart';

enum PixelPetType { cat, puppy, owl, fox, dragon }

class PixelPetModel {
  final String id;
  final PixelPetType type;
  final String name;
  final int price;
  final String soundWord;
  final Color accentColor;

  const PixelPetModel({
    required this.id,
    required this.type,
    required this.name,
    required this.price,
    required this.soundWord,
    required this.accentColor,
  });

  static const List<PixelPetModel> catalog = [
    PixelPetModel(
      id: 'cat',
      type: PixelPetType.cat,
      name: 'Pixel Cat',
      price: 1000,
      soundWord: 'Meow',
      accentColor: Color(0xFFF59E0B),
    ),
    PixelPetModel(
      id: 'puppy',
      type: PixelPetType.puppy,
      name: 'Pixel Puppy',
      price: 1500,
      soundWord: 'Woof',
      accentColor: Color(0xFF92400E),
    ),
    PixelPetModel(
      id: 'owl',
      type: PixelPetType.owl,
      name: 'Pixel Owl',
      price: 2000,
      soundWord: 'Hoot',
      accentColor: Color(0xFF7C3AED),
    ),
    PixelPetModel(
      id: 'fox',
      type: PixelPetType.fox,
      name: 'Pixel Fox',
      price: 2500,
      soundWord: 'Yip',
      accentColor: Color(0xFFEA580C),
    ),
    PixelPetModel(
      id: 'dragon',
      type: PixelPetType.dragon,
      name: 'Pixel Dragon',
      price: 3000,
      soundWord: 'Roar',
      accentColor: Color(0xFF059669),
    ),
  ];

  static PixelPetModel? byId(String id) {
    for (final pet in catalog) {
      if (pet.id == id) return pet;
    }
    return null;
  }
}
