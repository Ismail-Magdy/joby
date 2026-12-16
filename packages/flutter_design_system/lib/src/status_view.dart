import 'package:flutter/material.dart';

import 'tokens.g.dart';

/// Empty and informational states, following the mobile "no saved talents" view.
class JobyStatusView extends StatelessWidget {
  const JobyStatusView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
  });

  final IconData icon;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final body = message;
    final theme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: JobySpace.huge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    JobyColors.primary.withValues(alpha: 0.08),
                    JobyColors.primary.withValues(alpha: 0.18),
                  ],
                ),
              ),
              child: Icon(
                icon,
                size: 56,
                color: JobyColors.primary.withValues(alpha: 0.55),
              ),
            ),
            const SizedBox(height: JobySpace.xxl),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.bodyLarge?.copyWith(
                fontSize: JobyFontSize.heading,
                fontWeight: FontWeight.w700,
                color: JobyColors.textHeading,
              ),
            ),
            if (body != null) ...[
              const SizedBox(height: JobySpace.xs),
              Text(body, textAlign: TextAlign.center, style: theme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}
