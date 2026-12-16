import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The wordmark. Pass [color] to tint it, for example white on primary.
class JobyLogo extends StatelessWidget {
  const JobyLogo({super.key, this.height = 60, this.color});

  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color;
    return SvgPicture.asset(
      'assets/joby_logo.svg',
      package: 'joby_design_system',
      height: height,
      semanticsLabel: 'JOBY',
      colorFilter: tint == null
          ? null
          : ColorFilter.mode(tint, BlendMode.srcIn),
    );
  }
}
