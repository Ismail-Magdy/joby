import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../categories/domain/category.dart';
import '../../domain/job.dart';
import '../../domain/job_rules.dart';
import '../jobs_cubit.dart';
import 'company_logo.dart';
import 'job_preview.dart';

enum JobAction {
  edit,
  preview,
  publish,
  close,
  lock,
  unlock,
  duplicate,
  archive,
  restore,
  delete,
}

/// One job with its most likely next step as a button and the rest in a menu.
class JobRow extends StatelessWidget {
  const JobRow({
    super.key,
    required this.job,
    required this.today,
    required this.categories,
    required this.selected,
  });

  final Job job;
  final DateTime today;
  final List<Category> categories;
  final bool selected;

  Future<void> _edit(BuildContext context) async {
    final cubit = context.read<JobsCubit>();
    await Navigator.of(context).pushNamed(AppRoutes.editJob(job.id));
    await cubit.load();
  }

  Future<void> _run(BuildContext context, JobAction action) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<JobsCubit>();

    Future<void> change(
      Future<void> Function() body,
      String success, {
      Future<void> Function()? undo,
    }) async {
      await runAction(context, body, success: success, undo: undo);
    }

    Future<bool> ask(String message, String label, {bool destructive = false}) =>
        confirm(
          context,
          title: label,
          message: message,
          confirmLabel: label,
          destructive: destructive,
        );

    switch (action) {
      case JobAction.edit:
        await _edit(context);
      case JobAction.preview:
        await showJobPreview(context, job);
      case JobAction.publish:
        // An incomplete job opens in the editor, which shows what is missing.
        if (publishProblems(job, today).isNotEmpty) {
          showMessage(
            ScaffoldMessenger.of(context),
            l10n.errorIncompleteJob,
            isError: true,
          );
          await _edit(context);
        } else if (await ask(l10n.confirmPublish(job.titleEn), l10n.publish) &&
            context.mounted) {
          await change(
            () => cubit.mutate((repository) => repository.publish(job)),
            l10n.jobPublished,
          );
        }
      case JobAction.close:
        if (await ask(l10n.confirmClose(job.titleEn), l10n.closeJob) &&
            context.mounted) {
          await change(
            () => cubit.mutate((repository) => repository.close(job.id)),
            l10n.jobClosed,
          );
        }
      case JobAction.lock:
        if (await ask(l10n.confirmLock(job.titleEn), l10n.lockDetails) &&
            context.mounted) {
          await change(
            () => cubit.mutate(
              (repository) =>
                  repository.setVisibility(job.id, JobVisibility.locked),
            ),
            l10n.jobLockedDone,
          );
        }
      case JobAction.unlock:
        if (await ask(l10n.confirmUnlock(job.titleEn), l10n.unlockDetails) &&
            context.mounted) {
          await change(
            () => cubit.mutate(
              (repository) =>
                  repository.setVisibility(job.id, JobVisibility.public),
            ),
            l10n.jobUnlockedDone,
          );
        }
      case JobAction.duplicate:
        await change(
          () => cubit.mutate((repository) => repository.duplicate(job.id)),
          l10n.jobDuplicated,
        );
      case JobAction.archive:
        await change(
          () => cubit.mutate((repository) => repository.archive(job.id)),
          l10n.jobsArchived(1),
          undo: () => cubit.mutate((repository) => repository.undoArchive(job)),
        );
      case JobAction.restore:
        await change(
          () => cubit.mutate((repository) => repository.restore(job.id)),
          l10n.jobRestored,
        );
      case JobAction.delete:
        if (await ask(
              l10n.confirmDelete(job.titleEn),
              l10n.deleteDraft,
              destructive: true,
            ) &&
            context.mounted) {
          await change(
            () => cubit.mutate((repository) => repository.deleteDraft(job.id)),
            l10n.jobDeleted,
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final status = job.statusOn(today);
    final end = job.expiresAt;
    final soon =
        status == JobStatus.published &&
        end != null &&
        end.difference(today).inDays <= 7;
    final category = [
      for (final item in categories)
        if (item.id == job.categoryId) item.name(language),
    ].join();
    final title = language == 'ar' && job.titleAr.isNotEmpty
        ? job.titleAr
        : job.titleEn;

    final (JobAction primary, String primaryLabel) = switch (status) {
      JobStatus.draft => (JobAction.publish, l10n.publish),
      JobStatus.published => (JobAction.close, l10n.closeJob),
      JobStatus.expired => (JobAction.edit, l10n.renew),
      JobStatus.archived => (JobAction.restore, l10n.restore),
    };

    final menu = <(JobAction, String, IconData)>[
      (JobAction.edit, l10n.edit, Icons.edit_outlined),
      (JobAction.preview, l10n.preview, Icons.visibility_outlined),
      (JobAction.duplicate, l10n.duplicate, Icons.copy_outlined),
      if (job.visibility == JobVisibility.locked)
        (JobAction.unlock, l10n.unlockDetails, Icons.lock_open_outlined)
      else
        (JobAction.lock, l10n.lockDetails, Icons.lock_outline),
      if (status != JobStatus.archived)
        (JobAction.archive, l10n.archive, Icons.inventory_2_outlined),
      if (status == JobStatus.draft)
        (JobAction.delete, l10n.deleteDraft, Icons.delete_outline),
    ];

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.isEmpty ? l10n.untitled : title,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          job.companyName.isEmpty ? l10n.noCompany : job.companyName,
          style: const TextStyle(
            color: JobyColors.primary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: JobySpace.xs),
        Wrap(
          spacing: JobySpace.xs,
          runSpacing: JobySpace.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusTag(status),
            if (job.visibility == JobVisibility.locked)
              Tag(l10n.visibilityLocked, icon: Icons.lock_outline),
            if (category.isNotEmpty) Tag(category),
            if (end != null)
              Tag(
                l10n.closesOn(material.formatMediumDate(end)),
                color: soon ? JobyColors.warning : null,
                icon: soon ? Icons.warning_amber_rounded : Icons.event_outlined,
              )
            else
              Tag(l10n.noClosingDate, icon: Icons.all_inclusive),
            Tag(
              l10n.jobStats(job.views, job.applyClicks),
              icon: Icons.bar_chart_rounded,
            ),
          ],
        ),
      ],
    );

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextButton(
          onPressed: () => _run(context, primary),
          child: Text(primaryLabel),
        ),
        PopupMenuButton<JobAction>(
          tooltip: l10n.moreActions,
          onSelected: (action) => _run(context, action),
          itemBuilder: (context) => [
            for (final (action, label, icon) in menu)
              PopupMenuItem(
                value: action,
                child: Row(
                  children: [
                    Icon(icon, color: JobyColors.iconMuted),
                    const SizedBox(width: JobySpace.md),
                    Text(label),
                  ],
                ),
              ),
          ],
        ),
      ],
    );

    final checkbox = Checkbox(
      value: selected,
      onChanged: (_) => context.read<JobsCubit>().toggle(job.id),
      semanticLabel: l10n.selectJob(job.titleEn),
    );

    return SoftCard(
      selected: selected,
      onTap: () => _edit(context),
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth >= 640
            ? Row(
                children: [
                  checkbox,
                  const SizedBox(width: JobySpace.sm),
                  CompanyLogo(
                    name: job.companyName,
                    bytes: job.companyLogo,
                    logoKey: job.companyLogoKey,
                  ),
                  const SizedBox(width: JobySpace.md),
                  Expanded(child: info),
                  actions,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      checkbox,
                      Expanded(child: info),
                    ],
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: actions,
                  ),
                ],
              ),
      ),
    );
  }
}
