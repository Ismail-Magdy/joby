import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/job.dart';
import '../jobs_cubit.dart';
import 'company_logo.dart';
import 'job_preview.dart';

/// Rejected suggestions: look again, send back to the queue, or delete.
class RejectedList extends StatelessWidget {
  const RejectedList({super.key, required this.jobs});

  final List<Job> jobs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    if (jobs.isEmpty) {
      return JobyStatusView(
        icon: Icons.block_outlined,
        title: l10n.rejectedEmptyTitle,
        message: l10n.rejectedEmptyBody,
      );
    }
    return PageBody(
      maxWidth: 800,
      children: [
        for (final job in jobs)
          SoftCard(
            key: ValueKey(job.id),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CompanyLogo(
                      name: job.companyName,
                      bytes: job.companyLogo,
                      logoKey: job.companyLogoKey,
                    ),
                    const SizedBox(width: JobySpace.md),
                    Expanded(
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
                              Tag(
                                job.rejectionReason,
                                color: JobyColors.error,
                                icon: Icons.block_outlined,
                              ),
                              Tag(material.formatMediumDate(job.updatedAt)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: JobySpace.xs,
                  children: [
                    TextButton(
                      onPressed: () => showJobPreview(context, job),
                      child: Text(l10n.preview),
                    ),
                    TextButton(
                      onPressed: () {
                        final cubit = context.read<JobsCubit>();
                        runAction(
                          context,
                          () => cubit.mutate(
                            (repository) => repository.reopen(job.id),
                          ),
                          success: l10n.jobReturned,
                        );
                      },
                      child: Text(l10n.returnToQueue),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: JobyColors.error,
                      ),
                      onPressed: () => _delete(context, job),
                      child: Text(l10n.delete),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _delete(BuildContext context, Job job) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<JobsCubit>();
    final confirmed = await confirm(
      context,
      title: l10n.delete,
      message: l10n.confirmDelete(job.titleEn),
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await runAction(
      context,
      () => cubit.mutate((repository) => repository.deleteRejected(job.id)),
      success: l10n.jobDeleted,
    );
  }
}
