import 'package:flutter/material.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/widgets/common.dart';

class Kpi {
  const Kpi({
    required this.label,
    required this.value,
    required this.icon,
    this.onTap,
  });

  final String label;
  final int value;
  final IconData icon;
  final VoidCallback? onTap;
}

/// Headline numbers, two or four to a row.
class KpiGrid extends StatelessWidget {
  const KpiGrid({super.key, required this.items});

  final List<Kpi> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720 ? 4 : 2;
        final width =
            (constraints.maxWidth - (columns - 1) * JobySpace.md) / columns;
        return Wrap(
          spacing: JobySpace.md,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: SoftCard(
                  onTap: item.onTap,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(item.icon, color: JobyColors.primary),
                      const SizedBox(height: JobySpace.xs),
                      Text(
                        MaterialLocalizations.of(
                          context,
                        ).formatDecimal(item.value),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        item.label,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
