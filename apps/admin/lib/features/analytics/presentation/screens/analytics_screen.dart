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
  /// The preset length, or `0` for a chosen period.
  int _days = 30;
  DateTimeRange? _range;

  Future<void> _chooseRange() async {
    final cubit = context.read<LoadCubit<AnalyticsReport>>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _range,
      // The API answers for a year at most.
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _days = 0;
      _range = picked;
    });
    await cubit.load(
      using: () => widget.repository.fetchRange(picked.start, picked.end),
    );
  }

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
              error: state.error,
              onRetry: cubit.load,
              builder: (context, report) => PageBody(
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Wrap(
                      spacing: JobySpace.sm,
                      runSpacing: JobySpace.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SegmentedButton<int>(
                          emptySelectionAllowed: true,
                          segments: [
                            for (final days in const [1, 7, 30, 90])
                              ButtonSegment(
                                value: days,
                                label: Text(
                                  days == 1 ? l10n.today : l10n.lastDays(days),
                                ),
                              ),
                          ],
                          selected: {if (_days > 0) _days},
                          onSelectionChanged: (value) {
                            if (value.isEmpty) return;
                            final days = value.first;
                            setState(() {
                              _days = days;
                              _range = null;
                            });
                            cubit.load(
                              using: () => widget.repository.fetch(days: days),
                            );
                          },
                        ),
                        OutlinedButton.icon(
                          onPressed: _chooseRange,
                          icon: const Icon(Icons.date_range_outlined),
                          label: Text(switch (_range) {
                            null => l10n.customRange,
                            final range =>
                              '${MaterialLocalizations.of(context).formatShortDate(range.start)}'
                                  ' – '
                                  '${MaterialLocalizations.of(context).formatShortDate(range.end)}',
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: JobySpace.lg),
                  KpiGrid(
                    items: [
                      Kpi(
                        label: l10n.totalJobs,
                        value: report.jobs.total,
                        icon: Icons.work_outline_rounded,
                      ),
                      Kpi(
                        label: l10n.statusPublished,
                        value: report.jobs.published,
                        icon: Icons.check_circle_outline,
                      ),
                      Kpi(
                        label: l10n.visibilityLocked,
                        value: report.jobs.locked,
                        icon: Icons.lock_outline,
                      ),
                      Kpi(
                        label: l10n.statusExpired,
                        value: report.jobs.expired,
                        icon: Icons.schedule,
                      ),
                    ],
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
