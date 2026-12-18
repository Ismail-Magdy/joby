import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/di/injector.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/widgets/labels.dart';
import '../../../../l10n/app_localizations.dart';
import '../auth_cubit.dart';
import '../widgets/google_button.dart';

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

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      context.read<AuthCubit>().signInForDevelopment(_email.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final config = getIt<AppConfig>();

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
                              style: const TextStyle(color: JobyColors.error),
                            ),
                          ),
                        ),
                      if (state.submitting)
                        const Center(child: CircularProgressIndicator())
                      else if (config.googleClientId.isNotEmpty)
                        GoogleSignInButton(
                          clientId: config.googleClientId,
                          onIdToken: context.read<AuthCubit>().signInWithGoogle,
                          onError: context.read<AuthCubit>().signInFailed,
                        )
                      else if (!config.devSignIn)
                        Text(
                          l10n.signInNotConfigured,
                          textAlign: TextAlign.center,
                        ),
                      if (config.devSignIn) ...[
                        const SizedBox(height: JobySpace.xl),
                        Form(
                          key: _form,
                          child: TextFormField(
                            key: const Key('email'),
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.username],
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              hintText: l10n.emailHint,
                              prefixIcon: const Icon(Icons.email_outlined),
                            ),
                            validator: (value) =>
                                emailPattern.hasMatch(value?.trim() ?? '')
                                ? null
                                : l10n.validationEmail,
                          ),
                        ),
                        const SizedBox(height: JobySpace.md),
                        FilledButton(
                          onPressed: state.submitting ? null : _submit,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(
                              JobySize.buttonHeightLarge,
                            ),
                          ),
                          child: Text(l10n.devSignIn),
                        ),
                        const SizedBox(height: JobySpace.sm),
                        Text(
                          l10n.devSignInHint,
                          textAlign: TextAlign.center,
                          style: text.bodySmall,
                        ),
                      ],
                      const SizedBox(height: JobySpace.lg),
                      TextButton(
                        onPressed: context.read<LocaleCubit>().toggle,
                        child: Text(l10n.switchLanguage),
                      ),
                      Text(
                        [
                          getIt<AppConfig>().versionName,
                          getIt<AppConfig>().versionBuild,
                        ].where((part) => part.isNotEmpty).join(' · '),
                        key: const Key('app-version'),
                        textAlign: TextAlign.center,
                        style: text.bodySmall,
                      ),
                    ],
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
