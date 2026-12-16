import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/labels.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shell/presentation/admin_shell.dart';
import '../../domain/job.dart';
import '../../domain/job_rules.dart';
import '../jobs_cubit.dart';
import '../widgets/job_preview.dart';

/// Suggested jobs waiting for a decision. Nothing here is ever public until an
/// administrator publishes it.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AdminShell(
      section: AdminSection.review,
      child: BlocBuilder<JobsCubit, JobsState>(
        builder: (context, state) => LoadView<List<Job>>(
          status: state.status,
          data: state.jobs,
          onRetry: context.read<JobsCubit>().load,
          builder: (context, jobs) {
            final queue = jobs
                .where((job) => job.review == ReviewState.pending)
                .toList();
            if (queue.isEmpty) {
              return JobyStatusView(
                icon: Icons.task_alt_rounded,
                title: l10n.queueEmptyTitle,
                message: l10n.queueEmptyBody,
              );
            }
            return _queue(context, queue, jobs);
          },
        ),
      ),
    );
  }

  Widget _queue(BuildContext context, List<Job> queue, List<Job> all) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        Job? selected;
        for (final job in queue) {
          if (job.id == _selectedId) selected = job;
        }
        // Wide screens always show an item, so review is one click per job.
        if (wide) selected ??= queue.first;
        final current = selected;

        final list = ListView(
          padding: const EdgeInsets.all(JobySpace.lg),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: JobySpace.md),
              child: Text(l10n.queueCount(queue.length)),
            ),
            for (final job in queue)
              SoftCard(
                selected: job.id == current?.id,
                onTap: () => setState(() => _selectedId = job.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.titleEn,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(job.companyName),
                    const SizedBox(height: JobySpace.xs),
                    Wrap(
                      spacing: JobySpace.xs,
                      runSpacing: JobySpace.xs,
                      children: [
                        if (findDuplicate(job, all) != null)
                          Tag(
                            l10n.possibleDuplicate,
                            color: JobyColors.warning,
                            icon: Icons.copy_all_outlined,
                          ),
                        if (_missing(job).isNotEmpty)
                          Tag(
                            l10n.missingCount(_missing(job).length),
                            color: JobyColors.error,
                            icon: Icons.error_outline,
                          )
                        else
                          Tag(
                            l10n.ready,
                            color: JobyColors.success,
                            icon: Icons.check,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        );

        if (!wide) {
          return current == null
              ? list
              : _detail(context, current, queue, all, showBack: true);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: 320, child: list),
            const VerticalDivider(width: 1),
            Expanded(
              child: current == null
                  ? const SizedBox.shrink()
                  : _detail(context, current, queue, all, showBack: false),
            ),
          ],
        );
      },
    );
  }

  Set<JobField> _missing(Job job) =>
      publishProblems(job, dateOnly(DateTime.now()));

  /// Moves to the following item once one has been decided.
  String? _nextId(List<Job> queue, Job job) {
    final index = queue.indexWhere((item) => item.id == job.id);
    if (queue.length <= 1) return null;
    return queue[index + 1 < queue.length ? index + 1 : index - 1].id;
  }

  Future<void> _decide(
    BuildContext context,
    Job job,
    List<Job> queue, {
    required Future<void> Function(JobsCubit cubit) action,
    required String success,
  }) async {
    final cubit = context.read<JobsCubit>();
    final next = _nextId(queue, job);
    final done = await runAction(
      context,
      () => action(cubit),
      success: success,
      undo: () => cubit.mutate((repository) => repository.restoreSnapshot(job)),
    );
    if (done && mounted) setState(() => _selectedId = next);
  }

  Future<void> _edit(BuildContext context, Job job) async {
    final cubit = context.read<JobsCubit>();
    await Navigator.of(context).pushNamed(AppRoutes.editJob(job.id));
    await cubit.load();
  }

  Future<void> _reject(BuildContext context, Job job, List<Job> queue) async {
    final l10n = AppLocalizations.of(context);
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.rejectTitle),
        children: [
          for (final reason in [
            l10n.reasonDuplicate,
            l10n.reasonIrrelevant,
            l10n.reasonIncomplete,
            l10n.reasonSuspicious,
          ])
            SimpleDialogOption(
              padding: const EdgeInsets.symmetric(
                horizontal: JobySpace.xxl,
                vertical: JobySpace.md,
              ),
              onPressed: () => Navigator.of(context).pop(reason),
              child: Text(reason),
            ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: JobySpace.lg),
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.cancel),
              ),
            ),
          ),
        ],
      ),
    );
    if (reason == null || !context.mounted) return;
    await _decide(
      context,
      job,
      queue,
      action: (cubit) =>
          cubit.mutate((repository) => repository.reject(job.id, reason)),
      success: l10n.jobRejected,
    );
  }

  Widget _detail(
    BuildContext context,
    Job job,
    List<Job> queue,
    List<Job> all, {
    required bool showBack,
  }) {
    final l10n = AppLocalizations.of(context);
    final missing = _missing(job);
    final duplicate = findDuplicate(job, all);

    return Column(
      children: [
        Expanded(
          child: PageBody(
            maxWidth: 760,
            children: [
              if (showBack)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _selectedId = null),
                    icon: const Icon(Icons.arrow_back),
                    label: Text(l10n.backToQueue),
                  ),
                ),
              if (duplicate != null)
                SoftCard(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.copy_all_outlined,
                        color: JobyColors.warning,
                      ),
                      const SizedBox(width: JobySpace.md),
                      Expanded(
                        child: Text(l10n.duplicateOf(duplicate.titleEn)),
                      ),
                      TextButton(
                        onPressed: () => showJobPreview(context, duplicate),
                        child: Text(l10n.compare),
                      ),
                    ],
                  ),
                ),
              if (missing.isNotEmpty)
                SoftCard(
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: JobyColors.error),
                      const SizedBox(width: JobySpace.md),
                      Expanded(
                        child: Text(
                          l10n.missingFields(
                            missing.map(l10n.jobField).join(l10n.listSeparator),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (job.sourceUrl.isNotEmpty)
                SoftCard(
                  child: Row(
                    children: [
                      const Icon(Icons.link, color: JobyColors.iconMuted),
                      const SizedBox(width: JobySpace.md),
                      Expanded(
                        child: SelectableText(
                          job.sourceUrl,
                          textDirection: TextDirection.ltr,
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.copySource,
                        icon: const Icon(Icons.copy),
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          await Clipboard.setData(
                            ClipboardData(text: job.sourceUrl),
                          );
                          showMessage(messenger, l10n.copied);
                        },
                      ),
                    ],
                  ),
                ),
              SoftCard(child: JobPreview(key: ValueKey(job.id), job: job)),
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(JobySpace.md),
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: JobySpace.sm,
            runSpacing: JobySpace.xs,
            children: [
              TextButton(
                onPressed: () => _reject(context, job, queue),
                style: TextButton.styleFrom(
                  foregroundColor: JobyColors.error,
                ),
                child: Text(l10n.reject),
              ),
              OutlinedButton(
                onPressed: () => _decide(
                  context,
                  job,
                  queue,
                  action: (cubit) => cubit.mutate(
                    (repository) => repository.acceptAsDraft(job.id),
                  ),
                  success: l10n.jobSaved,
                ),
                child: Text(l10n.saveDraft),
              ),
              OutlinedButton(
                onPressed: () => _edit(context, job),
                child: Text(l10n.editAndPublish),
              ),
              Tooltip(
                message: missing.isEmpty ? '' : l10n.fixBeforePublish,
                child: FilledButton(
                  onPressed: missing.isEmpty
                      ? () => _decide(
                          context,
                          job,
                          queue,
                          action: (cubit) => cubit.mutate(
                            (repository) => repository.publish(job),
                          ),
                          success: l10n.jobPublished,
                        )
                      : null,
                  child: Text(l10n.approveAndPublish),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
