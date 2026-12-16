import 'package:flutter/services.dart';

/// Editing rules for the description format: `## ` starts a heading, `- ` a
/// bullet and `**text**` is bold. It stays plain text, so there is never any
/// HTML to sanitize. The website reads the same format.
const String headingPrefix = '## ';
const String bulletPrefix = '- ';

/// A `**bold**` run.
final RegExp boldPattern = RegExp(r'\*\*(?=\S)([^\n]*?\S)\*\*');

/// Adds [prefix] to every selected line, or removes it when all have it.
TextEditingValue toggleLinePrefix(TextEditingValue value, String prefix) {
  final text = value.text;
  final selection = value.selection.isValid
      ? value.selection
      : TextSelection.collapsed(offset: text.length);
  final start = selection.start == 0
      ? 0
      : text.lastIndexOf('\n', selection.start - 1) + 1;
  var end = text.indexOf('\n', selection.end);
  if (end < 0) end = text.length;

  final lines = text.substring(start, end).split('\n');
  final remove = lines.every((line) => line.startsWith(prefix));
  final changed = [
    for (final line in lines)
      if (remove)
        line.substring(prefix.length)
      else
        // A line is a heading or a bullet, never both.
        '$prefix${line.replaceFirst(RegExp('^(## |- )'), '')}',
  ].join('\n');

  return TextEditingValue(
    text: text.replaceRange(start, end, changed),
    selection: TextSelection.collapsed(offset: start + changed.length),
  );
}

/// Wraps the selection in `**`, or unwraps it when already bold.
TextEditingValue toggleBold(TextEditingValue value) {
  final text = value.text;
  final selection = value.selection.isValid
      ? value.selection
      : TextSelection.collapsed(offset: text.length);
  final start = selection.start;
  final end = selection.end;
  final selected = text.substring(start, end);

  final wrapped =
      start >= 2 &&
      end + 2 <= text.length &&
      text.substring(start - 2, start) == '**' &&
      text.substring(end, end + 2) == '**';
  if (wrapped) {
    return TextEditingValue(
      text: text.replaceRange(start - 2, end + 2, selected),
      selection: TextSelection(baseOffset: start - 2, extentOffset: end - 2),
    );
  }
  return TextEditingValue(
    text: text.replaceRange(start, end, '**$selected**'),
    selection: TextSelection(baseOffset: start + 2, extentOffset: end + 2),
  );
}

/// Enter on a bullet starts the next one; on an empty bullet it ends the list.
class BulletContinuationFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cursor = newValue.selection.baseOffset;
    final typedNewline =
        newValue.selection.isCollapsed &&
        cursor > 0 &&
        newValue.text.length == oldValue.text.length + 1 &&
        newValue.text[cursor - 1] == '\n';
    if (!typedNewline) return newValue;

    final lineStart = cursor < 2
        ? 0
        : newValue.text.lastIndexOf('\n', cursor - 2) + 1;
    final line = newValue.text.substring(lineStart, cursor - 1);
    if (!line.startsWith(bulletPrefix)) return newValue;

    if (line == bulletPrefix) {
      return TextEditingValue(
        text: newValue.text.replaceRange(lineStart, cursor, ''),
        selection: TextSelection.collapsed(offset: lineStart),
      );
    }
    return TextEditingValue(
      text: newValue.text.replaceRange(cursor, cursor, bulletPrefix),
      selection: TextSelection.collapsed(offset: cursor + bulletPrefix.length),
    );
  }
}
