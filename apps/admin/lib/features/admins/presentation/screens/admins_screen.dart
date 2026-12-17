import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/state/load_cubit.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../authentication/domain/admin_user.dart';
import '../../../authentication/presentation/auth_cubit.dart';
import '../../../authentication/presentation/screens/sign_in_screen.dart';
import '../../../shell/presentation/admin_shell.dart';
import '../../domain/admins_repository.dart';

class AdminsScreen extends StatelessWidget {
  const AdminsScreen({super.key, required this.repository});

  final AdminsRepository repository;

  Future<void> _invite(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<LoadCubit<List<AdminUser>>>();
    final result = await showDialog<({String name, String email})>(
      context: context,
      builder: (_) => const _InviteDialog(),
    );
    if (result == null || !context.mounted) return;
    await runAction(
      context,
      () => cubit.mutate(
        () => repository.invite(name: result.name, email: result.email),
      ),
      success: l10n.inviteSent(result.email),
    );
  }

  Future<void> _remove(
    BuildContext context,
    AdminUser admin, {
    required bool isSelf,
  }) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<LoadCubit<List<AdminUser>>>();
    final auth = context.read<AuthCubit>();
    final navigator = Navigator.of(context);
    final confirmed = await confirm(
      context,
      title: l10n.removeAdmin,
      message: isSelf ? l10n.confirmRemoveSelf : l10n.confirmDelete(admin.name),
      confirmLabel: l10n.removeAdmin,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final removed = await runAction(
      context,
      () => isSelf
          ? repository.remove(admin.id)
          : cubit.mutate(() => repository.remove(admin.id)),
      success: l10n.adminRemoved,
    );
    if (removed && isSelf) {
      await auth.signOut();
      await navigator.pushNamedAndRemoveUntil(AppRoutes.signIn, (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final me = context.watch<AuthCubit>().state.user?.id;

    return AdminShell(
      section: AdminSection.admins,
      actions: [
        FilledButton.icon(
          onPressed: () => _invite(context),
          icon: const Icon(Icons.person_add_alt),
          label: Text(l10n.inviteAdmin),
        ),
      ],
      child: BlocBuilder<LoadCubit<List<AdminUser>>, LoadState<List<AdminUser>>>(
        builder: (context, state) => LoadView<List<AdminUser>>(
          status: state.status,
          data: state.data,
          error: state.error,
          onRetry: context.read<LoadCubit<List<AdminUser>>>().load,
          builder: (context, admins) {
            final active = admins.where((admin) => !admin.invited).length;
            return PageBody(
              maxWidth: 800,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: JobySpace.md),
                  child: Text(l10n.equalAdmins),
                ),
                for (final admin in admins)
                  SoftCard(
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: JobyColors.tintBlue,
                          foregroundColor: JobyColors.primary,
                          child: Text(
                            admin.name.isEmpty
                                ? '?'
                                : admin.name[0].toUpperCase(),
                          ),
                        ),
                        const SizedBox(width: JobySpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                admin.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(admin.email),
                              const SizedBox(height: JobySpace.xxs),
                              Wrap(
                                spacing: JobySpace.xs,
                                runSpacing: JobySpace.xs,
                                children: [
                                  if (admin.id == me) Tag(l10n.you),
                                  if (admin.invited)
                                    Tag(
                                      l10n.invited,
                                      color: JobyColors.warning,
                                    ),
                                  Tag(
                                    l10n.addedOn(
                                      material.formatMediumDate(admin.addedAt),
                                    ),
                                  ),
                                  if (!admin.invited && active == 1)
                                    Tag(l10n.lastAdmin, icon: Icons.lock_outline),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: !admin.invited && active == 1
                              ? l10n.errorLastAdmin
                              : l10n.removeAdmin,
                          onPressed: !admin.invited && active == 1
                              ? null
                              : () => _remove(
                                  context,
                                  admin,
                                  isSelf: admin.id == me,
                                ),
                          icon: const Icon(Icons.person_remove_outlined),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InviteDialog extends StatefulWidget {
  const _InviteDialog();

  @override
  State<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<_InviteDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  void _send() {
    if (!_form.currentState!.validate()) return;
    Navigator.of(
      context,
    ).pop((name: _name.text.trim(), email: _email.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.inviteAdmin),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.name),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? l10n.validationRequired
                    : null,
              ),
              const SizedBox(height: JobySpace.md),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                onFieldSubmitted: (_) => _send(),
                decoration: InputDecoration(labelText: l10n.emailHint),
                validator: (value) => emailPattern.hasMatch(value?.trim() ?? '')
                    ? null
                    : l10n.validationEmail,
              ),
              const SizedBox(height: JobySpace.md),
              Text(
                l10n.inviteHelp,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _send, child: Text(l10n.sendInvite)),
      ],
    );
  }
}
