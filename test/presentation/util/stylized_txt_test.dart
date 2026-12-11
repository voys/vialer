import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:styled_text/styled_text.dart' as styled_text;
import 'package:vialer/presentation/util/stylized_txt.dart';

import '../../utils/widget_test_wrapper.dart';

void main() {
  /// The effective style of the span containing [text], merging the styles
  /// of all its parent spans.
  TextStyle? styleOf(WidgetTester tester, String text) {
    TextStyle? search(InlineSpan span, TextStyle? inherited) {
      if (span is! TextSpan) return null;
      final style = inherited?.merge(span.style) ?? span.style;
      if (span.text == text) return style;
      for (final child in span.children ?? const <InlineSpan>[]) {
        final found = search(child, style);
        if (found != null) return found;
      }
      return null;
    }

    final richText = tester.widget<RichText>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText && widget.text.toPlainText().contains(text),
      ),
    );
    return search(richText.text, null);
  }

  testWidgets('shows the text without the tags', (tester) async {
    await tester.pumpLocalizedWidget(const StyledText('Call <b>Reception</b>'));
    await tester.pump();

    expect(find.text('Call Reception', findRichText: true), findsOneWidget);
  });

  final cases = <String, Matcher>{
    'b': isA<TextStyle>().having(
      (s) => s.fontWeight,
      'fontWeight',
      FontWeight.bold,
    ),
    'i': isA<TextStyle>().having(
      (s) => s.fontStyle,
      'fontStyle',
      FontStyle.italic,
    ),
    'u': isA<TextStyle>().having(
      (s) => s.decoration,
      'decoration',
      TextDecoration.underline,
    ),
    's': isA<TextStyle>().having(
      (s) => s.decoration,
      'decoration',
      TextDecoration.lineThrough,
    ),
  };

  for (final MapEntry(key: tag, value: matcher) in cases.entries) {
    testWidgets('styles <$tag> by default', (tester) async {
      await tester.pumpLocalizedWidget(
        StyledText('A <$tag>tagged</$tag> word'),
      );
      await tester.pump();

      expect(styleOf(tester, 'tagged'), matcher);
      expect(styleOf(tester, ' word'), allOf(isNotNull, isNot(matcher)));
    });
  }

  testWidgets('supports custom tags', (tester) async {
    await tester.pumpLocalizedWidget(
      StyledText(
        'A <big>large</big> word',
        tags: {
          'big': styled_text.StyledTextTag(
            style: const TextStyle(fontSize: 40),
          ),
        },
      ),
    );
    await tester.pump();

    expect(styleOf(tester, 'large')?.fontSize, 40);
  });

  testWidgets('custom tags replace default tags', (tester) async {
    await tester.pumpLocalizedWidget(
      StyledText(
        'A <b>red</b> word',
        tags: {
          'b': styled_text.StyledTextTag(
            style: const TextStyle(color: Color(0xFFFF0000)),
          ),
        },
      ),
    );
    await tester.pump();

    final style = styleOf(tester, 'red');
    expect(style?.color, const Color(0xFFFF0000));
    expect(style?.fontWeight, isNot(FontWeight.bold));
  });
}
