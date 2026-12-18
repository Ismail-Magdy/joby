import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../core/config/app_config.dart';
import '../../../core/di/injector.dart';
import '../../../core/localization/locale_cubit.dart';
import '../../../core/routing/app_routes.dart';
import '../../../l10n/app_localizations.dart';
import '../../authentication/presentation/auth_cubit.dart';

enum AdminSection {
  overview(AppRoutes.overview, Icons.dashboard_rounded),
  jobs(AppRoutes.jobs, Icons.work_outline_rounded),
  review(AppRoutes.review, Icons.fact_check_outlined),
  categories(AppRoutes.categories, Icons.category_outlined),
  admins(AppRoutes.admins, Icons.group_outlined),
  analytics(AppRoutes.analytics, Icons.bar_chart_rounded),
  audit(AppRoutes.audit, Icons.history_rounded),
  sources(AppRoutes.sources, Icons.rss_feed_rounded),
  feedback(AppRoutes.feedback, Icons.forum_outlined);

  const AdminSection(this.route, this.icon);

  final String route;
  final IconData icon;

  String label(AppLocalizations l10n) => switch (this) {
    AdminSection.overview => l10n.navOverview,
    AdminSection.jobs => l10n.navJobs,
    AdminSection.review => l10n.navReview,
    AdminSection.categories => l10n.navCategories,
    AdminSection.admins => l10n.navAdmins,
    AdminSection.analytics => l10n.navAnalytics,
    AdminSection.audit => l10n.navAudit,
    AdminSection.sources => l10n.navSources,
    AdminSection.feedback => l10n.navFeedback,
  };
}

/// Wide screens get a side rail; narrow screens get the mobile app's pill bar,
/// with the less frequent sections behind "More".
class AdminShell extends StatelessWidget {
  const AdminShell({
    super.key,
    required this.section,
    required this.child,
    this.actions = const [],
  });

  final AdminSection section;
  final Widget child;
  final List<Widget> actions;

  /// How many sections the pill bar shows before "More".
  static const int _primaryCount = 3;

  void _go(BuildContext context, AdminSection target) {
    if (target != section) {
      Navigator.of(context).pushReplacementNamed(target.route);
    }
  }

  Future<void> _signOut(BuildContext context) async {
    final navigator = Navigator.of(context);
    await context.read<AuthCubit>().signOut();
    await navigator.pushNamedAndRemoveUntil(AppRoutes.signIn, (_) => false);
  }

  Future<void> _more(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final locale = context.read<LocaleCubit>();
    final choice = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final item in AdminSection.values.skip(_primaryCount))
                ListTile(
                  leading: Icon(item.icon, color: JobyColors.primary),
                  title: Text(item.label(l10n)),
                  selected: item == section,
                  onTap: () => Navigator.of(context).pop(item),
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(l10n.switchLanguage),
                onTap: () => Navigator.of(context).pop('language'),
              ),
              ListTile(
                leading: const Icon(Icons.logout, color: JobyColors.danger),
                title: Text(l10n.signOut),
                onTap: () => Navigator.of(context).pop('signOut'),
              ),
              const _VersionLabel(onDark: false),
              const SizedBox(height: JobySpace.sm),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    if (choice is AdminSection) _go(context, choice);
    if (choice == 'language') locale.toggle();
    if (choice == 'signOut') await _signOut(context);
  }

  Widget _rail(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: NavigationRail(
              selectedIndex: section.index,
              onDestinationSelected: (index) =>
                  _go(context, AdminSection.values[index]),
              labelType: NavigationRailLabelType.all,
              leading: const Padding(
                padding: EdgeInsets.all(JobySpace.xs),
                child: JobyLogo(height: 36, color: JobyColors.onPrimary),
              ),
              trailing: Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: l10n.switchLanguage,
                      color: JobyColors.onPrimary,
                      onPressed: context.read<LocaleCubit>().toggle,
                      icon: const Icon(Icons.language),
                    ),
                    IconButton(
                      tooltip: l10n.signOut,
                      color: JobyColors.onPrimary,
                      onPressed: () => _signOut(context),
                      icon: const Icon(Icons.logout),
                    ),
                    const _VersionLabel(onDark: true),
                    const SizedBox(height: JobySpace.md),
                  ],
                ),
              ),
              destinations: [
                for (final item in AdminSection.values)
                  NavigationRailDestination(
                    icon: Icon(item.icon),
                    label: Text(item.label(l10n)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= JobyBreakpoint.wide;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(section.label(l10n)),
        actions: [...actions, const SizedBox(width: JobySpace.md)],
      ),
      body: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _rail(context),
                Expanded(child: child),
              ],
            )
          : child,
      bottomNavigationBar: isWide
          ? null
          : JobyPillNavBar(
              items: [
                for (final item in AdminSection.values.take(_primaryCount))
                  (icon: item.icon, label: item.label(l10n)),
                (icon: Icons.more_horiz, label: l10n.more),
              ],
              currentIndex: section.index < _primaryCount
                  ? section.index
                  : _primaryCount,
              onSelected: (index) => index == _primaryCount
                  ? _more(context)
                  : _go(context, AdminSection.values[index]),
            ),
    );
  }
}

/// The version of this deployment, so it is clear which one is open.
class _VersionLabel extends StatelessWidget {
  const _VersionLabel({required this.onDark});

  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final config = getIt<AppConfig>();
    final color = onDark
        ? JobyColors.onPrimary.withValues(alpha: 0.75)
        : Theme.of(context).hintColor;
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: color,
      fontSize: 10,
    );
    return Padding(
      padding: const EdgeInsets.only(top: JobySpace.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(config.versionName, style: style, textAlign: TextAlign.center),
          if (config.versionBuild.isNotEmpty)
            Text(
              config.versionBuild,
              style: style,
              textAlign: TextAlign.center,
            ),
        ],
      ),
    );
  }
}
