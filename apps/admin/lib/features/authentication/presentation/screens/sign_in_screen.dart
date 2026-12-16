import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../l10n/app_localizations.dart';

/// Layout of the mobile auth screen. Authentication belongs to the next phase,
/// so the form is disabled.
class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;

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
                    style: text.titleLarge?.copyWith(
                      fontSize: JobyFontSize.body,
                      fontWeight: FontWeight.normal,
                      color: JobyColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: JobySpace.huge),
                  TextField(
                    enabled: false,
                    decoration: InputDecoration(
                      hintText: l10n.emailHint,
                      prefixIcon: const Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: JobySpace.lg),
                  TextField(
                    enabled: false,
                    obscureText: true,
                    decoration: InputDecoration(
                      hintText: l10n.passwordHint,
                      prefixIcon: const Icon(Icons.lock_outline),
                    ),
                  ),
                  const SizedBox(height: JobySpace.xxxl),
                  FilledButton(
                    onPressed: null,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(
                        JobySize.buttonHeightLarge,
                      ),
                    ),
                    child: Text(l10n.signIn),
                  ),
                  const SizedBox(height: JobySpace.md),
                  Text(
                    l10n.signInUnavailable,
                    textAlign: TextAlign.center,
                    style: text.bodySmall,
                  ),
                  const SizedBox(height: JobySpace.lg),
                  TextButton(
                    onPressed: context.read<LocaleCubit>().toggle,
                    child: Text(l10n.switchLanguage),
                  ),
                  if (kDebugMode)
                    TextButton(
                      onPressed: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.dashboard),
                      child: Text(l10n.previewLayout),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
