import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/state/load_cubit.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shell/presentation/admin_shell.dart';
import '../../domain/job_source.dart';
import '../../domain/sources_repository.dart';

/// Where the collector looks for openings.
class SourcesScreen extends StatelessWidget {
  const SourcesScreen({super.key, required this.repository});

  final SourcesRepository repository;

  Future<void> _edit(BuildContext context, [JobSourceFeed? source]) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<LoadCubit<List<JobSourceFeed>>>();
    final result = await showDialog<JobSourceFeed>(
      context: context,
      builder: (_) => _SourceDialog(source: source),
    );
    if (result == null || !context.mounted) return;
    await runAction(
      context,
      () => cubit.mutate(() => repository.save(result)),
      success: l10n.sourceSaved,
    );
  }

  Future<void> _delete(BuildContext context, JobSourceFeed source) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<LoadCubit<List<JobSourceFeed>>>();
    final confirmed = await confirm(
      context,
      title: l10n.delete,
      message: l10n.confirmDelete(source.name),
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await runAction(
      context,
      () => cubit.mutate(() => repository.delete(source.id)),
      success: l10n.sourceDeleted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    return AdminShell(
      section: AdminSection.sources,
      actions: [
        FilledButton.icon(
          onPressed: () => _edit(context),
          icon: const Icon(Icons.add),
          label: Text(l10n.newSource),
        ),
      ],
      child:
          BlocBuilder<
            LoadCubit<List<JobSourceFeed>>,
            LoadState<List<JobSourceFeed>>
          >(
            builder: (context, state) => LoadView<List<JobSourceFeed>>(
              status: state.status,
              data: state.data,
              error: state.error,
              onRetry: context.read<LoadCubit<List<JobSourceFeed>>>().load,
              builder: (context, sources) => PageBody(
                maxWidth: 800,
                children: [
                  Text(
                    l10n.sourcesHelp,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: JobySpace.md),
                  if (sources.isEmpty)
                    JobyStatusView(
                      icon: Icons.rss_feed_rounded,
                      title: l10n.sourcesEmptyTitle,
                      message: l10n.sourcesEmptyBody,
                    ),
                  for (final source in sources)
                    SoftCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  source.name,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                Text(
                                  source.url,
                                  textDirection: TextDirection.ltr,
                                ),
                                Text(
                                  switch (source.lastRunAt) {
                                    null => l10n.sourceNeverRun,
                                    final at =>
                                      '${material.formatMediumDate(at)} · '
                                          '${source.lastResult}',
                                  },
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Tooltip(
                            message: l10n.sourceActive,
                            child: Switch(
                              value: source.active,
                              onChanged: (active) => runAction(
                                context,
                                () => context
                                    .read<LoadCubit<List<JobSourceFeed>>>()
                                    .mutate(
                                      () => repository.save(
                                        source.withActive(active),
                                      ),
                                    ),
                                success: l10n.sourceSaved,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.edit,
                            onPressed: () => _edit(context, source),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: l10n.delete,
                            onPressed: () => _delete(context, source),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
    );
  }
}

class _SourceDialog extends StatefulWidget {
  const _SourceDialog({this.source});

  final JobSourceFeed? source;

  @override
  State<_SourceDialog> createState() => _SourceDialogState();
}

class _SourceDialogState extends State<_SourceDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.source?.name);
  late final _url = TextEditingController(text: widget.source?.url);
  late final _company = TextEditingController(text: widget.source?.companyName);
  late final _terms = TextEditingController(text: widget.source?.termsNote);
  late SourceKind _kind = widget.source?.kind ?? SourceKind.greenhouse;

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    _company.dispose();
    _terms.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.of(context).pop(
      JobSourceFeed(
        id: widget.source?.id ?? '',
        name: _name.text.trim(),
        kind: _kind,
        url: _url.text.trim(),
        companyName: _company.text.trim(),
        termsNote: _terms.text.trim(),
        active: widget.source?.active ?? false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String? required(String? value) =>
        (value ?? '').trim().isEmpty ? l10n.validationRequired : null;

    return AlertDialog(
      title: Text(widget.source == null ? l10n.newSource : l10n.editSource),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  autofocus: true,
                  decoration: InputDecoration(labelText: l10n.name),
                  validator: required,
                ),
                const SizedBox(height: JobySpace.md),
                DropdownButtonFormField<SourceKind>(
                  initialValue: _kind,
                  decoration: InputDecoration(labelText: l10n.sourceKind),
                  items: [
                    for (final kind in SourceKind.values)
                      DropdownMenuItem(value: kind, child: Text(kind.name)),
                  ],
                  onChanged: (value) => _kind = value ?? _kind,
                ),
                const SizedBox(height: JobySpace.md),
                TextFormField(
                  controller: _url,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: l10n.sourceUrl,
                    helperText: l10n.sourceUrlHelp,
                    helperMaxLines: 4,
                  ),
                  validator: (value) =>
                      Uri.tryParse(value?.trim() ?? '')?.scheme == 'https'
                      ? null
                      : l10n.validationUrl,
                ),
                const SizedBox(height: JobySpace.md),
                TextFormField(
                  controller: _company,
                  decoration: InputDecoration(labelText: l10n.fieldCompany),
                ),
                const SizedBox(height: JobySpace.md),
                TextFormField(
                  controller: _terms,
                  maxLength: 500,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: l10n.sourceTerms,
                    helperText: l10n.sourceTermsHelp,
                    helperMaxLines: 3,
                  ),
                  validator: required,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}
