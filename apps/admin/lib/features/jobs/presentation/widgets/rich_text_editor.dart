import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:joby_design_system/joby_design_system.dart';

import '../../../../l10n/app_localizations.dart';
import 'rich_text_editing.dart';

const int maxDescriptionLength = 5000;

/// Shows headings and bold text as such while they are typed.
class RichTextController extends TextEditingController {
  RichTextController({super.text});

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    // Keeps the underline of an input method that is still composing.
    if (withComposing &&
        value.composing.isValid &&
        !value.composing.isCollapsed) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    const marker = TextStyle(color: JobyColors.textSecondary);
    const bold = TextStyle(fontWeight: FontWeight.bold);
    final spans = <TextSpan>[];
    final lines = text.split('\n');

    for (final (index, line) in lines.indexed) {
      final heading = line.startsWith(headingPrefix);
      final prefix = heading
          ? headingPrefix
          : line.startsWith(bulletPrefix)
          ? bulletPrefix
          : '';
      final body = line.substring(prefix.length);
      final parts = <TextSpan>[TextSpan(text: prefix, style: marker)];

      var last = 0;
      for (final match in boldPattern.allMatches(body)) {
        parts
          ..add(TextSpan(text: body.substring(last, match.start)))
          ..add(const TextSpan(text: '**', style: marker))
          ..add(TextSpan(text: match.group(1), style: bold))
          ..add(const TextSpan(text: '**', style: marker));
        last = match.end;
      }
      parts.add(TextSpan(text: body.substring(last)));
      if (index < lines.length - 1) parts.add(const TextSpan(text: '\n'));
      spans.add(TextSpan(style: heading ? bold : null, children: parts));
    }
    return TextSpan(style: style, children: spans);
  }
}

/// A description field with heading, bold and bullet tools.
class RichTextEditor extends StatefulWidget {
  const RichTextEditor({
    super.key,
    required this.controller,
    required this.label,
    required this.onChanged,
    required this.textDirection,
    this.errorText,
    this.fieldKey,
  });

  final RichTextController controller;
  final String label;
  final VoidCallback onChanged;
  final TextDirection textDirection;
  final String? errorText;
  final Key? fieldKey;

  @override
  State<RichTextEditor> createState() => _RichTextEditorState();
}

class _RichTextEditorState extends State<RichTextEditor> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _apply(TextEditingValue Function(TextEditingValue value) edit) {
    final next = edit(widget.controller.value);
    if (next.text.length > maxDescriptionLength) return;
    widget.controller.value = next;
    _focus.requestFocus();
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    Widget tool(IconData icon, String tooltip, VoidCallback onPressed) =>
        IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Icon(icon, size: JobySpace.xl),
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: JobySpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            children: [
              tool(
                Icons.title,
                l10n.formatHeading,
                () => _apply((v) => toggleLinePrefix(v, headingPrefix)),
              ),
              tool(Icons.format_bold, l10n.formatBold, () => _apply(toggleBold)),
              tool(
                Icons.format_list_bulleted,
                l10n.formatBullets,
                () => _apply((v) => toggleLinePrefix(v, bulletPrefix)),
              ),
            ],
          ),
          CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.keyB, control: true):
                  () => _apply(toggleBold),
              const SingleActivator(LogicalKeyboardKey.keyB, meta: true): () =>
                  _apply(toggleBold),
            },
            child: TextField(
              key: widget.fieldKey,
              controller: widget.controller,
              focusNode: _focus,
              onChanged: (_) => widget.onChanged(),
              minLines: 6,
              maxLines: 18,
              maxLength: maxDescriptionLength,
              textDirection: widget.textDirection,
              keyboardType: TextInputType.multiline,
              inputFormatters: [BulletContinuationFormatter()],
              decoration: InputDecoration(
                labelText: widget.label,
                alignLabelWithHint: true,
                errorText: widget.errorText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
