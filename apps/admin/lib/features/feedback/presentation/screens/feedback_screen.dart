import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/state/load_cubit.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shell/presentation/admin_shell.dart';
import '../../domain/feedback_item.dart';
import '../../domain/feedback_repository.dart';

/// Complaints and suggestions visitors sent from the website.
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key, required this.repository});

  final FeedbackRepository repository;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  /// `null` shows everything.
  FeedbackStatus? _filter;

  Future<void> _setStatus(FeedbackItem item, FeedbackStatus status) {
    final l10n = AppLocalizations.of(context);
    return runAction(
      context,
      () => context.read<LoadCubit<List<FeedbackItem>>>().mutate(
        () => widget.repository.setStatus(item.id, status),
      ),
      success: l10n.feedbackUpdated,
    );
  }

  Future<void> _delete(FeedbackItem item) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<LoadCubit<List<FeedbackItem>>>();
    final confirmed = await confirm(
      context,
      title: l10n.delete,
      message: l10n.feedbackConfirmDelete,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await runAction(
      context,
      () => cubit.mutate(() => widget.repository.delete(item.id)),
      success: l10n.feedbackDeleted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AdminShell(
      section: AdminSection.feedback,
      child:
          BlocBuilder<
            LoadCubit<List<FeedbackItem>>,
            LoadState<List<FeedbackItem>>
          >(
            builder: (context, state) => LoadView<List<FeedbackItem>>(
              status: state.status,
              data: state.data,
              error: state.error,
              onRetry: context.read<LoadCubit<List<FeedbackItem>>>().load,
              builder: (context, all) {
                final shown = [
                  for (final item in all)
                    if (_filter == null || item.status == _filter) item,
                ];
                int count(FeedbackStatus? status) => status == null
                    ? all.length
                    : all.where((item) => item.status == status).length;
                return PageBody(
                  maxWidth: 800,
                  children: [
                    Wrap(
                      spacing: JobySpace.xs,
                      runSpacing: JobySpace.xs,
                      children: [
                        for (final status in <FeedbackStatus?>[
                          null,
                          ...FeedbackStatus.values,
                        ])
                          ChoiceChip(
                            key: Key('filter-${status?.api ?? 'all'}'),
                            label: Text(
                              '${status == null ? l10n.feedbackAll : _statusLabel(l10n, status)} '
                              '(${count(status)})',
                            ),
                            selected: _filter == status,
                            onSelected: (_) => setState(() => _filter = status),
                          ),
                      ],
                    ),
                    const SizedBox(height: JobySpace.md),
                    if (shown.isEmpty)
                      JobyStatusView(
                        icon: Icons.forum_outlined,
                        title: l10n.feedbackEmptyTitle,
                        message: l10n.feedbackEmptyBody,
                      ),
                    for (final item in shown) _card(context, l10n, item),
                  ],
                );
              },
            ),
          ),
    );
  }

  String _statusLabel(AppLocalizations l10n, FeedbackStatus status) =>
      switch (status) {
        FeedbackStatus.received => l10n.feedbackNew,
        FeedbackStatus.read => l10n.feedbackRead,
        FeedbackStatus.resolved => l10n.feedbackResolved,
      };

  String _kindLabel(AppLocalizations l10n, FeedbackKind kind) =>
      switch (kind) {
        FeedbackKind.complaint => l10n.feedbackComplaint,
        FeedbackKind.suggestion => l10n.feedbackSuggestion,
        FeedbackKind.other => l10n.feedbackOther,
      };

  Widget _card(BuildContext context, AppLocalizations l10n, FeedbackItem item) {
    final theme = Theme.of(context);
    final material = MaterialLocalizations.of(context);
    final sender = [
      if (item.name.isNotEmpty) item.name,
      if (item.contact.isNotEmpty) item.contact,
    ].join(' · ');
    return SoftCard(
      key: Key('feedback-${item.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: JobySpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Chip(
                label: Text(_kindLabel(l10n, item.kind)),
                visualDensity: VisualDensity.compact,
              ),
              Chip(
                label: Text(_statusLabel(l10n, item.status)),
                visualDensity: VisualDensity.compact,
                backgroundColor: item.status == FeedbackStatus.received
                    ? JobyColors.tintBlue
                    : null,
              ),
              Text(
                material.formatMediumDate(item.createdAt),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: JobySpace.xs),
          // Plain text from a visitor: shown as text, never interpreted.
          SelectableText(item.message, textDirection: _directionOf(item)),
          if (sender.isNotEmpty) ...[
            const SizedBox(height: JobySpace.xs),
            SelectableText(sender, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: JobySpace.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (item.status != FeedbackStatus.read)
                TextButton(
                  key: Key('mark-read-${item.id}'),
                  onPressed: () => _setStatus(item, FeedbackStatus.read),
                  child: Text(l10n.feedbackMarkRead),
                ),
              if (item.status != FeedbackStatus.resolved)
                TextButton(
                  key: Key('mark-resolved-${item.id}'),
                  onPressed: () => _setStatus(item, FeedbackStatus.resolved),
                  child: Text(l10n.feedbackMarkResolved),
                ),
              IconButton(
                key: Key('delete-${item.id}'),
                tooltip: l10n.delete,
                onPressed: () => _delete(item),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The visitor wrote in the language of the page they used.
  TextDirection _directionOf(FeedbackItem item) =>
      item.locale == 'ar' ? TextDirection.rtl : TextDirection.ltr;
}
