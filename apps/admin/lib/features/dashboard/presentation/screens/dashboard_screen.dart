import 'package:flutter/material.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/di/injector.dart';
import '../../../../l10n/app_localizations.dart';

/// Responsive shell with placeholder sections. It shows no data.
///
/// Wide screens get a side rail; narrow screens get the mobile app's pill bar.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _index = 0;

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = <JobyNavItem>[
      (icon: Icons.dashboard_rounded, label: l10n.dashboardTitle),
      (icon: Icons.work_outline_rounded, label: l10n.jobsTitle),
      (icon: Icons.category_outlined, label: l10n.categoriesTitle),
    ];
    final isWide = MediaQuery.sizeOf(context).width >= JobyBreakpoint.wide;
    final content = JobyStatusView(
      icon: items[_index].icon,
      title: l10n.comingSoon,
      message: getIt<AppConfig>().hasBackend
          ? l10n.backendConfigured
          : l10n.backendMissing,
    );

    return Scaffold(
      appBar: AppBar(title: Text(items[_index].label)),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: _select,
                  labelType: NavigationRailLabelType.all,
                  leading: const Padding(
                    padding: EdgeInsets.all(JobySpace.xs),
                    child: JobyLogo(height: 36, color: JobyColors.onPrimary),
                  ),
                  destinations: [
                    for (final item in items)
                      NavigationRailDestination(
                        icon: Icon(item.icon),
                        label: Text(item.label),
                      ),
                  ],
                ),
                Expanded(child: content),
              ],
            )
          : content,
      bottomNavigationBar: isWide
          ? null
          : JobyPillNavBar(
              items: items,
              currentIndex: _index,
              onSelected: _select,
            ),
    );
  }
}
