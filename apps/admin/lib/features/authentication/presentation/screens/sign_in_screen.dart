import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/di/injector.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/labels.dart';
import '../../../../l10n/app_localizations.dart';
import '../auth_cubit.dart';

final RegExp emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// The layout of the mobile auth screen.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      context.read<AuthCubit>().signIn(_email.text, _password.text);
    }
  }

  Future<void> _forgotPassword() async {
    final cubit = context.read<AuthCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final email = await showDialog<String>(
      context: context,
      builder: (_) => _ResetDialog(initial: _email.text),
    );
    if (email == null) return;
    await cubit.sendPasswordReset(email);
    showMessage(messenger, l10n.resetSent);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;

    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (before, after) => before.user == null && after.user != null,
      listener: (context, state) =>
          Navigator.of(context).pushReplacementNamed(AppRoutes.overview),
      builder: (context, state) {
        final error = state.error;
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: JobySpace.xxl,
                  vertical: JobySpace.xxxl,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Form(
                    key: _form,
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(child: JobyLogo()),
                          const SizedBox(height: JobySpace.sm),
                          Text(
                            l10n.signInTitle,
                            textAlign: TextAlign.center,
                            style: text.bodyMedium?.copyWith(
                              color: JobyColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: JobySpace.huge),
                          TextFormField(
                            key: const Key('email'),
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.username],
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              hintText: l10n.emailHint,
                              prefixIcon: const Icon(Icons.email_outlined),
                            ),
                            validator: (value) =>
                                emailPattern.hasMatch(value?.trim() ?? '')
                                ? null
                                : l10n.validationEmail,
                          ),
                          const SizedBox(height: JobySpace.lg),
                          TextFormField(
                            key: const Key('password'),
                            controller: _password,
                            obscureText: _obscure,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              hintText: l10n.passwordHint,
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: _obscure
                                    ? l10n.showPassword
                                    : l10n.hidePassword,
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                              ),
                            ),
                            validator: (value) => (value ?? '').isEmpty
                                ? l10n.validationPassword
                                : null,
                          ),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(
                              onPressed: _forgotPassword,
                              child: Text(l10n.forgotPassword),
                            ),
                          ),
                          if (error != null)
                            Semantics(
                              liveRegion: true,
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  bottom: JobySpace.md,
                                ),
                                child: Text(
                                  l10n.failure(error),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: JobyColors.error,
                                  ),
                                ),
                              ),
                            ),
                          FilledButton(
                            onPressed: state.submitting ? null : _submit,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(
                                JobySize.buttonHeightLarge,
                              ),
                            ),
                            child: state.submitting
                                ? const SizedBox.square(
                                    dimension: JobySpace.xl,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(l10n.signIn),
                          ),
                          const SizedBox(height: JobySpace.md),
                          Text(
                            getIt<AppConfig>().demoEnabled
                                ? l10n.demoSignInHint
                                : l10n.errorDemoDisabled,
                            textAlign: TextAlign.center,
                            style: text.bodySmall,
                          ),
                          const SizedBox(height: JobySpace.lg),
                          TextButton(
                            onPressed: context.read<LocaleCubit>().toggle,
                            child: Text(l10n.switchLanguage),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ResetDialog extends StatefulWidget {
  const _ResetDialog({required this.initial});

  final String initial;

  @override
  State<_ResetDialog> createState() => _ResetDialogState();
}

class _ResetDialogState extends State<_ResetDialog> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _send() {
    if (_form.currentState!.validate()) {
      Navigator.of(context).pop(_email.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.forgotPassword),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Form(
          key: _form,
          child: TextFormField(
            controller: _email,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            onFieldSubmitted: (_) => _send(),
            decoration: InputDecoration(
              hintText: l10n.emailHint,
              prefixIcon: const Icon(Icons.email_outlined),
            ),
            validator: (value) => emailPattern.hasMatch(value?.trim() ?? '')
                ? null
                : l10n.validationEmail,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _send, child: Text(l10n.sendReset)),
      ],
    );
  }
}
