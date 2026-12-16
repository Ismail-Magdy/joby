import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:joby_design_system/joby_design_system.dart';

/// The company logo, or its initial as in the mobile seeker card.
class CompanyLogo extends StatelessWidget {
  const CompanyLogo({
    super.key,
    required this.name,
    this.bytes,
    this.size = JobySpace.huge,
  });

  final String name;
  final Uint8List? bytes;
  final double size;

  @override
  Widget build(BuildContext context) {
    final image = bytes;
    final initial = Center(
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: const TextStyle(
          color: JobyColors.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: JobyColors.tintBlue,
          borderRadius: BorderRadius.circular(JobyRadius.buttonSmall),
        ),
        child: image == null
            ? initial
            : Image.memory(
                image,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => initial,
              ),
      ),
    );
  }
}
