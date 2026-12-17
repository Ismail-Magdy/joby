import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/state/load_cubit.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/labels.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shell/presentation/admin_shell.dart';
import '../../domain/audit_entry.dart';

/// Who changed what. Entries cannot be edited or removed.
class AuditScreen extends StatefulWidget {
  const AuditScreen({super.key});

  @override
  State<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends State<AuditScreen> {
  static const int _pageSize = 10;

  String? _actor;
  AuditAction? _action;
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);

    return AdminShell(
      section: AdminSection.audit,
      child:
          BlocBuilder<
            LoadCubit<List<AuditEntry>>,
            LoadState<List<AuditEntry>>
          >(
            builder: (context, state) => LoadView<List<AuditEntry>>(
              status: state.status,
              data: state.data,
              error: state.error,
              onRetry: context.read<LoadCubit<List<AuditEntry>>>().load,
              builder: (context, entries) {
                final found = [
                  for (final entry in entries)
                    if ((_actor == null || entry.actor == _actor) &&
                        (_action == null || entry.action == _action))
                      entry,
                ];
                final pageCount = found.isEmpty
                    ? 1
                    : (found.length + _pageSize - 1) ~/ _pageSize;
                final page = _page.clamp(0, pageCount - 1);
                final actors = {for (final entry in entries) entry.actor};

                return PageBody(
                  maxWidth: 800,
                  children: [
                    Wrap(
                      spacing: JobySpace.md,
                      runSpacing: JobySpace.md,
                      children: [
                        SizedBox(
                          width: 240,
                          child: DropdownButtonFormField<String?>(
                            initialValue: _actor,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: l10n.filterActor,
                            ),
                            items: [
                              DropdownMenuItem<String?>(child: Text(l10n.all)),
                              for (final actor in actors)
                                DropdownMenuItem<String?>(
                                  value: actor,
                                  child: Text(actor),
                                ),
                            ],
                            onChanged: (value) => setState(() {
                              _actor = value;
                              _page = 0;
                            }),
                          ),
                        ),
                        SizedBox(
                          width: 240,
                          child: DropdownButtonFormField<AuditAction?>(
                            initialValue: _action,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: l10n.filterAction,
                            ),
                            items: [
                              DropdownMenuItem<AuditAction?>(
                                child: Text(l10n.all),
                              ),
                              for (final action in AuditAction.values)
                                DropdownMenuItem<AuditAction?>(
                                  value: action,
                                  child: Text(l10n.auditAction(action)),
                                ),
                            ],
                            onChanged: (value) => setState(() {
                              _action = value;
                              _page = 0;
                            }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: JobySpace.lg),
                    if (found.isEmpty)
                      JobyStatusView(
                        icon: Icons.history_rounded,
                        title: l10n.noDataTitle,
                        message: l10n.noMatchBody,
                      ),
                    for (final entry
                        in found.skip(page * _pageSize).take(_pageSize))
                      SoftCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${l10n.auditAction(entry.action)}: '
                              '${entry.subject}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${entry.actor} · '
                              '${material.formatMediumDate(entry.at)} · '
                              '${material.formatTimeOfDay(TimeOfDay.fromDateTime(entry.at))}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    Pager(
                      page: page,
                      pageCount: pageCount,
                      onChanged: (value) => setState(() => _page = value),
                    ),
                  ],
                );
              },
            ),
          ),
    );
  }
}
