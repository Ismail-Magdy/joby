import 'package:flutter/material.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../l10n/app_localizations.dart';
import '../data/app_failure.dart';
import 'labels.dart';

/// A result message, coloured like the mobile feedback dialog.
void showMessage(
  ScaffoldMessengerState messenger,
  String message, {
  bool isError = false,
  String? undoLabel,
  VoidCallback? onUndo,
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? JobyColors.error : JobyColors.success,
        duration: const Duration(seconds: 6),
        showCloseIcon: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(JobyRadius.control),
        ),
        content: Text(message),
        action: onUndo == null || undoLabel == null
            ? null
            : SnackBarAction(
                label: undoLabel,
                textColor: JobyColors.onPrimary,
                onPressed: onUndo,
              ),
      ),
    );
}

/// Runs [action] and reports the outcome. Returns whether it succeeded.
///
/// The messenger is read first, so the message survives a screen change.
Future<bool> runAction(
  BuildContext context,
  Future<void> Function() action, {
  required String success,
  Future<void> Function()? undo,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  try {
    await action();
    showMessage(
      messenger,
      success,
      undoLabel: l10n.undo,
      onUndo: undo == null
          ? null
          : () async {
              try {
                await undo();
                showMessage(messenger, l10n.undone);
              } on AppFailure catch (error) {
                showMessage(
                  messenger,
                  l10n.failure(error.code),
                  isError: true,
                );
              }
            },
    );
    return true;
  } on AppFailure catch (error) {
    showMessage(messenger, l10n.failure(error.code), isError: true);
    return false;
  }
}

/// Asks before an action that is hard to reverse.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Text(message),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          style: destructive ? JobyTheme.destructiveButton : null,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
