import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/state/load_cubit.dart';
import '../../../../core/widgets/common.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../analytics/domain/analytics_report.dart';
import '../../../analytics/presentation/widgets/kpi.dart';
import '../../../jobs/domain/job.dart';
import '../../../jobs/domain/job_rules.dart';
import '../../../shell/presentation/admin_shell.dart';

typedef OverviewData = ({List<Job> jobs, AnalyticsReport week});

/// What needs attention today, each item one tap from the fix.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Future<void> _open(BuildContext context, String route) async {
    final cubit = context.read<LoadCubit<OverviewData>>();
    await Navigator.of(context).pushNamed(route);
    await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AdminShell(
      section: AdminSection.overview,
      actions: [
        FilledButton.icon(
          onPressed: () => _open(context, AppRoutes.newJob),
          icon: const Icon(Icons.add),
          label: Text(l10n.newJob),
        ),
      ],
      child: BlocBuilder<LoadCubit<OverviewData>, LoadState<OverviewData>>(
        builder: (context, state) => LoadView<OverviewData>(
          status: state.status,
          data: state.data,
          error: state.error,
          onRetry: context.read<LoadCubit<OverviewData>>().load,
          builder: _content,
        ),
      ),
    );
  }

  Widget _content(BuildContext context, OverviewData data) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final today = dateOnly(DateTime.now());
    final listed = data.jobs
        .where((job) => job.review == ReviewState.none)
        .toList();
    final pending = data.jobs
        .where((job) => job.review == ReviewState.pending)
        .length;
    int withStatus(JobStatus status) =>
        listed.where((job) => job.statusOn(today) == status).length;
    final expiring = listed.where((job) {
      final end = job.expiresAt;
      return job.statusOn(today) == JobStatus.published &&
          end != null &&
          end.difference(today).inDays <= 7;
    }).toList()..sort((a, b) => a.expiresAt!.compareTo(b.expiresAt!));
    final drafts = listed
        .where((job) => job.statusOn(today) == JobStatus.draft)
        .toList();

    void go(String route, [Object? arguments]) => Navigator.of(
      context,
    ).pushReplacementNamed(route, arguments: arguments);

    Widget jobList(String title, List<Job> jobs, String Function(Job) detail) =>
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              if (jobs.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: JobySpace.sm),
                  child: Text(l10n.nothingHere),
                ),
              for (final job in jobs.take(5))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(job.titleEn),
                  subtitle: Text(detail(job)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _open(context, AppRoutes.editJob(job.id)),
                ),
            ],
          ),
        );

    return PageBody(
      children: [
        if (pending > 0)
          SoftCard(
            selected: true,
            onTap: () => go(AppRoutes.review),
            child: Row(
              children: [
                const Icon(Icons.fact_check_outlined, color: JobyColors.primary),
                const SizedBox(width: JobySpace.md),
                Expanded(child: Text(l10n.queueCount(pending))),
                Text(
                  l10n.reviewNow,
                  style: const TextStyle(
                    color: JobyColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        KpiGrid(
          items: [
            Kpi(
              label: l10n.statusPublished,
              value: withStatus(JobStatus.published),
              icon: Icons.check_circle_outline,
              onTap: () => go(AppRoutes.jobs, JobStatus.published),
            ),
            Kpi(
              label: l10n.statusDraft,
              value: withStatus(JobStatus.draft),
              icon: Icons.edit_outlined,
              onTap: () => go(AppRoutes.jobs, JobStatus.draft),
            ),
            Kpi(
              label: l10n.viewsThisWeek,
              value: data.week.totals[AnalyticsEvent.jobDetailsView] ?? 0,
              icon: Icons.visibility_outlined,
              onTap: () => go(AppRoutes.analytics),
            ),
            Kpi(
              label: l10n.appliesThisWeek,
              value: data.week.totals[AnalyticsEvent.applyNowClick] ?? 0,
              icon: Icons.send_rounded,
              onTap: () => go(AppRoutes.analytics),
            ),
          ],
        ),
        jobList(
          l10n.expiringSoon,
          expiring,
          (job) => l10n.closesOn(material.formatMediumDate(job.expiresAt!)),
        ),
        jobList(l10n.draftsToFinish, drafts, (job) => job.companyName),
      ],
    );
  }
}
