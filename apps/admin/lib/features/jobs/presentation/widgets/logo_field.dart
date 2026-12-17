import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../core/di/injector.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/logo.dart';
import 'company_logo.dart';

/// Upload, preview and remove the logo of a company.
class LogoField extends StatefulWidget {
  const LogoField({
    super.key,
    required this.name,
    required this.bytes,
    required this.logoKey,
    required this.onChanged,
    required this.onRemove,
  });

  final String name;
  final Uint8List? bytes;
  /// The logo already stored for this company, if any.
  final String? logoKey;
  final ValueChanged<Uint8List> onChanged;
  final VoidCallback onRemove;

  @override
  State<LogoField> createState() => _LogoFieldState();
}

class _LogoFieldState extends State<LogoField> {
  LogoProblem? _problem;
  bool _busy = false;

  Future<LogoProblem?> _inspect(Uint8List bytes) async {
    final problem = checkLogo(bytes);
    if (problem != null) return problem;
    try {
      // Only the header is read here, so a huge image is not decoded.
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      final tooBig =
          descriptor.width > maxLogoSide || descriptor.height > maxLogoSide;
      descriptor.dispose();
      buffer.dispose();
      return tooBig ? LogoProblem.tooLarge : null;
    } on Exception {
      return LogoProblem.unreadable;
    }
  }

  Future<void> _pick() async {
    setState(() => _busy = true);
    try {
      final bytes = await getIt<LogoPicker>().pick();
      if (bytes == null) return;
      final problem = await _inspect(bytes);
      if (!mounted) return;
      setState(() => _problem = problem);
      if (problem == null) widget.onChanged(bytes);
    } on Exception {
      if (mounted) setState(() => _problem = LogoProblem.unreadable);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final problem = _problem;
    final hasLogo = widget.bytes != null || widget.logoKey != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: JobySpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CompanyLogo(
                name: widget.name,
                bytes: widget.bytes,
                logoKey: widget.logoKey,
                size: JobySize.buttonHeightLarge,
              ),
              const SizedBox(width: JobySpace.md),
              Expanded(
                child: Wrap(
                  spacing: JobySpace.xs,
                  runSpacing: JobySpace.xs,
                  children: [
                    TextButton.icon(
                      onPressed: _busy ? null : _pick,
                      icon: const Icon(Icons.upload_outlined),
                      label: Text(
                        hasLogo ? l10n.changeLogo : l10n.uploadLogo,
                      ),
                    ),
                    if (hasLogo)
                      TextButton.icon(
                        onPressed: () {
                          setState(() => _problem = null);
                          widget.onRemove();
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: Text(l10n.removeLogo),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: JobySpace.xxs),
          Semantics(
            liveRegion: true,
            child: Text(
              switch (problem) {
                null => l10n.logoHelp,
                LogoProblem.tooLarge => l10n.logoTooLarge,
                LogoProblem.unsupportedType => l10n.logoType,
                LogoProblem.unreadable => l10n.logoUnreadable,
              },
              style: problem == null
                  ? Theme.of(context).textTheme.bodySmall
                  : const TextStyle(color: JobyColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
