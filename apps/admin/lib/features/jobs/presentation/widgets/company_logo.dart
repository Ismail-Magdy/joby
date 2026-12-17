import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/di/injector.dart';

/// The company logo, or its initial as in the mobile seeker card.
class CompanyLogo extends StatelessWidget {
  const CompanyLogo({
    super.key,
    required this.name,
    this.bytes,
    this.logoKey,
    this.size = JobySpace.huge,
  });

  final String name;
  /// A chosen file, shown in preference to the stored logo.
  final Uint8List? bytes;
  final String? logoKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final image = bytes;
    final key = logoKey;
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
        child: image != null
            ? Image.memory(
                image,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => initial,
              )
            : key != null
            ? Image.network(
                getIt<AppConfig>().logoUrl(key),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => initial,
              )
            : initial,
      ),
    );
  }
}
