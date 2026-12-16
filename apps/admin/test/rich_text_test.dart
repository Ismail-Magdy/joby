import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joby_admin/features/jobs/presentation/widgets/rich_text_editing.dart';

TextEditingValue value(String text, [int? start, int? end]) => TextEditingValue(
  text: text,
  selection: TextSelection(
    baseOffset: start ?? text.length,
    extentOffset: end ?? start ?? text.length,
  ),
);

void main() {
  test('adds and removes a heading on the current line', () {
    final added = toggleLinePrefix(value('one\ntwo', 5), headingPrefix);
    expect(added.text, 'one\n## two');
    expect(toggleLinePrefix(added, headingPrefix).text, 'one\ntwo');
  });

  test('turns every selected line into a bullet, replacing headings', () {
    final result = toggleLinePrefix(value('## a\nb', 0, 6), bulletPrefix);
    expect(result.text, '- a\n- b');
  });

  test('wraps and unwraps bold text', () {
    final bold = toggleBold(value('a word', 2, 6));
    expect(bold.text, 'a **word**');
    expect(toggleBold(bold).text, 'a word');
  });

  test('enter continues a list and ends it on an empty item', () {
    final formatter = BulletContinuationFormatter();
    expect(
      formatter.formatEditUpdate(value('- a'), value('- a\n')).text,
      '- a\n- ',
    );
    expect(
      formatter.formatEditUpdate(value('- a\n- '), value('- a\n- \n')).text,
      '- a\n',
    );
  });
}
