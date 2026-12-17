import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shell/presentation/admin_shell.dart';
import '../../domain/job.dart';
import '../../domain/job_query.dart';
import '../../domain/job_rules.dart';
import '../../../../core/widgets/labels.dart';
import '../jobs_cubit.dart';
import '../widgets/job_actions.dart';

/// The main working screen: find a job and act on it in one step.
class JobsScreen extends StatelessWidget {
  const JobsScreen({super.key});

  Future<void> _create(BuildContext context) async {
    final cubit = context.read<JobsCubit>();
    await Navigator.of(context).pushNamed(AppRoutes.newJob);
    await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AdminShell(
      section: AdminSection.jobs,
      actions: [
        FilledButton.icon(
          onPressed: () => _create(context),
          icon: const Icon(Icons.add),
          label: Text(l10n.newJob),
        ),
      ],
      child: BlocBuilder<JobsCubit, JobsState>(
        builder: (context, state) => LoadView<List<Job>>(
          status: state.status,
          data: state.jobs,
          error: state.error,
          onRetry: context.read<JobsCubit>().load,
          builder: (context, jobs) => _content(context, state, jobs),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, JobsState state, List<Job> jobs) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<JobsCubit>();
    final today = dateOnly(DateTime.now());
    final page = queryJobs(jobs, state.query, today);
    final listed = jobs.where((job) => job.review == ReviewState.none);

    int count(JobStatus? status) => listed.where((job) {
      final actual = job.statusOn(today);
      return status == null ? actual != JobStatus.archived : actual == status;
    }).length;

    return PageBody(
      children: [
        Wrap(
          spacing: JobySpace.xs,
          runSpacing: JobySpace.xs,
          children: [
            for (final status in <JobStatus?>[null, ...JobStatus.values])
              ChoiceChip(
                label: Text(
                  '${status == null ? l10n.all : l10n.jobStatus(status)}'
                  ' (${count(status)})',
                ),
                selected: state.query.status == status,
                onSelected: (_) => cubit.show(state.query.withStatus(status)),
              ),
          ],
        ),
        const SizedBox(height: JobySpace.md),
        _Filters(
          query: state.query,
          state: state,
          onChanged: cubit.show,
        ),
        const SizedBox(height: JobySpace.md),
        if (state.selected.isNotEmpty)
          SoftCard(
            selected: true,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: JobySpace.md,
              children: [
                Text(l10n.selectedCount(state.selected.length)),
                Wrap(
                  spacing: JobySpace.xs,
                  children: [
                    TextButton(
                      onPressed: cubit.clearSelection,
                      child: Text(l10n.clearSelection),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _archiveSelected(context),
                      icon: const Icon(Icons.inventory_2_outlined),
                      label: Text(l10n.archive),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (page.items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: JobySpace.huge),
            child: Column(
              children: [
                JobyStatusView(
                  icon: Icons.work_outline_rounded,
                  title: listed.isEmpty ? l10n.noJobsTitle : l10n.noMatchTitle,
                  message: listed.isEmpty ? l10n.noJobsBody : l10n.noMatchBody,
                ),
                const SizedBox(height: JobySpace.lg),
                if (listed.isEmpty)
                  FilledButton(
                    onPressed: () => _create(context),
                    child: Text(l10n.newJob),
                  )
                else
                  TextButton(
                    onPressed: () => cubit.show(const JobQuery()),
                    child: Text(l10n.clearFilters),
                  ),
              ],
            ),
          )
        else
          for (final job in page.items)
            JobRow(
              key: ValueKey(job.id),
              job: job,
              today: today,
              categories: state.categories,
              selected: state.selected.contains(job.id),
            ),
        Pager(
          page: page.page,
          pageCount: page.pageCount,
          onChanged: (value) => cubit.show(state.query.withPage(value)),
        ),
      ],
    );
  }

  Future<void> _archiveSelected(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<JobsCubit>();
    final count = cubit.state.selected.length;
    final confirmed = await confirm(
      context,
      title: l10n.archive,
      message: l10n.confirmArchiveMany(count),
      confirmLabel: l10n.archive,
    );
    if (!confirmed || !context.mounted) return;
    await runAction(
      context,
      cubit.archiveSelected,
      success: l10n.jobsArchived(count),
    );
  }
}

class _Filters extends StatefulWidget {
  const _Filters({
    required this.query,
    required this.state,
    required this.onChanged,
  });

  final JobQuery query;
  final JobsState state;
  final ValueChanged<JobQuery> onChanged;

  @override
  State<_Filters> createState() => _FiltersState();
}

class _FiltersState extends State<_Filters> {
  late final _search = TextEditingController(text: widget.query.search);

  @override
  void didUpdateWidget(_Filters oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keeps the box in step when the filters are cleared elsewhere.
    if (widget.query.search != _search.text) _search.text = widget.query.search;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final query = widget.query;

    Widget box(Widget child) => SizedBox(width: 220, child: child);

    return Wrap(
      spacing: JobySpace.md,
      runSpacing: JobySpace.md,
      children: [
        SizedBox(
          width: 320,
          child: TextField(
            key: const Key('jobSearch'),
            controller: _search,
            onChanged: (value) => widget.onChanged(query.withSearch(value)),
            decoration: InputDecoration(
              hintText: l10n.searchJobs,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: query.search.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.clearFilters,
                      onPressed: () => widget.onChanged(query.withSearch('')),
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
        ),
        box(
          DropdownButtonFormField<String?>(
            key: ValueKey('category-${query.categoryId}'),
            initialValue: query.categoryId,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.fieldCategory),
            items: [
              DropdownMenuItem<String?>(child: Text(l10n.all)),
              for (final category in widget.state.categories)
                DropdownMenuItem<String?>(
                  value: category.id,
                  child: Text(
                    category.name(language),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) => widget.onChanged(query.withCategory(value)),
          ),
        ),
        box(
          DropdownButtonFormField<JobVisibility?>(
            key: ValueKey('visibility-${query.visibility}'),
            initialValue: query.visibility,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.fieldVisibility),
            items: [
              DropdownMenuItem<JobVisibility?>(child: Text(l10n.all)),
              for (final value in JobVisibility.values)
                DropdownMenuItem<JobVisibility?>(
                  value: value,
                  child: Text(l10n.visibility(value)),
                ),
            ],
            onChanged: (value) => widget.onChanged(query.withVisibility(value)),
          ),
        ),
        box(
          DropdownButtonFormField<JobSort>(
            key: ValueKey(query.sort),
            initialValue: query.sort,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.sortBy),
            items: [
              DropdownMenuItem(
                value: JobSort.updated,
                child: Text(l10n.sortUpdated),
              ),
              DropdownMenuItem(
                value: JobSort.closing,
                child: Text(l10n.sortClosing),
              ),
              DropdownMenuItem(
                value: JobSort.views,
                child: Text(l10n.sortViews),
              ),
              DropdownMenuItem(
                value: JobSort.title,
                child: Text(l10n.sortTitle),
              ),
            ],
            onChanged: (value) {
              if (value != null) widget.onChanged(query.withSort(value));
            },
          ),
        ),
      ],
    );
  }
}
