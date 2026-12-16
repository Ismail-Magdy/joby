import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/state/load_cubit.dart';
import '../../../../core/widgets/common.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shell/presentation/admin_shell.dart';
import '../../domain/analytics_report.dart';
import '../../domain/analytics_repository.dart';
import '../widgets/kpi.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key, required this.repository});

  final AnalyticsRepository repository;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<LoadCubit<AnalyticsReport>>();

    return AdminShell(
      section: AdminSection.analytics,
      child:
          BlocBuilder<LoadCubit<AnalyticsReport>, LoadState<AnalyticsReport>>(
            builder: (context, state) => LoadView<AnalyticsReport>(
              status: state.status,
              data: state.data,
              onRetry: cubit.load,
              builder: (context, report) => PageBody(
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SegmentedButton<int>(
                      segments: [
                        for (final days in const [7, 30, 90])
                          ButtonSegment(
                            value: days,
                            label: Text(l10n.lastDays(days)),
                          ),
                      ],
                      selected: {_days},
                      onSelectionChanged: (value) {
                        final days = value.first;
                        setState(() => _days = days);
                        cubit.load(
                          using: () => widget.repository.fetch(days: days),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: JobySpace.lg),
                  if (report.isEmpty)
                    JobyStatusView(
                      icon: Icons.bar_chart_rounded,
                      title: l10n.noDataTitle,
                      message: l10n.noDataBody,
                    )
                  else ...[
                    KpiGrid(
                      items: [
                        for (final event in AnalyticsEvent.values)
                          Kpi(
                            label: eventLabel(l10n, event),
                            value: report.totals[event] ?? 0,
                            icon: switch (event) {
                              AnalyticsEvent.jobCardClick =>
                                Icons.touch_app_rounded,
                              AnalyticsEvent.jobDetailsView =>
                                Icons.visibility_outlined,
                              AnalyticsEvent.lockedJobClick =>
                                Icons.lock_outline,
                              AnalyticsEvent.applyNowClick =>
                                Icons.send_rounded,
                            },
                          ),
                      ],
                    ),
                    SoftCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.viewsPerDay,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: JobySpace.lg),
                          _Bars(report.viewsByDay),
                        ],
                      ),
                    ),
                    SoftCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.topJobs,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          for (final job in report.topJobs)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(job.title),
                              subtitle: Text(
                                l10n.jobStats(job.views, job.applyClicks),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
    );
  }
}

String eventLabel(AppLocalizations l10n, AnalyticsEvent event) =>
    switch (event) {
      AnalyticsEvent.jobCardClick => l10n.eventCardClick,
      AnalyticsEvent.jobDetailsView => l10n.eventDetailsView,
      AnalyticsEvent.lockedJobClick => l10n.eventLockedClick,
      AnalyticsEvent.applyNowClick => l10n.eventApplyClick,
    };

/// One bar per day. Each bar has a tooltip with its date and count.
class _Bars extends StatelessWidget {
  const _Bars(this.days);

  final List<DailyCount> days;

  static const double _height = 160;

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    final highest = days.fold<int>(
      1,
      (max, day) => day.count > max ? day.count : max,
    );
    return SizedBox(
      height: _height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final day in days)
            Expanded(
              child: Tooltip(
                message:
                    '${material.formatMediumDate(day.day)}: '
                    '${material.formatDecimal(day.count)}',
                child: Container(
                  height: _height * day.count / highest,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: const BoxDecoration(
                    color: JobyColors.primary,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(JobyRadius.chip),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
