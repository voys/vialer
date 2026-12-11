import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/features/call/widgets/call_button.dart';
import 'package:vialer/presentation/resources/theme.dart';

import '../../../../utils/widget_test_wrapper.dart';

void main() {
  FloatingActionButton fab(WidgetTester tester) =>
      tester.widget(find.byType(FloatingActionButton));

  final variants =
      <
        String,
        ({
          Widget Function({VoidCallback? onPressed, Key? key}) build,
          String hint,
          FaIconData icon,
          bool isGreen,
        })
      >{
        'answer': (
          build: ({onPressed, key}) =>
              CallButton.answer(onPressed: onPressed, key: key),
          hint: 'Answer',
          icon: FontAwesomeIcons.solidPhone,
          isGreen: true,
        ),
        'decline': (
          build: ({onPressed, key}) =>
              CallButton.decline(onPressed: onPressed, key: key),
          hint: 'Decline',
          icon: FontAwesomeIcons.solidPhoneHangup,
          isGreen: false,
        ),
        'call': (
          build: ({onPressed, key}) =>
              CallButton.call(onPressed: onPressed, key: key),
          hint: 'Call',
          icon: FontAwesomeIcons.solidPhone,
          isGreen: true,
        ),
        'hangUp': (
          build: ({onPressed, key}) =>
              CallButton.hangUp(onPressed: onPressed, key: key),
          hint: 'Hang up',
          icon: FontAwesomeIcons.solidPhoneHangup,
          isGreen: false,
        ),
      };

  for (final MapEntry(key: name, value: variant) in variants.entries) {
    group('CallButton.$name', () {
      testWidgets('is coloured and labelled for its purpose', (tester) async {
        final context = await tester.pumpLocalizedWidget(
          variant.build(onPressed: () {}),
        );
        final colors = context.brand.theme.colors;

        expect(
          fab(tester).backgroundColor,
          variant.isGreen ? colors.green1 : colors.red1,
        );
        expect(find.byIcon(variant.icon.data), findsOneWidget);
        expect(
          tester.getSemantics(find.byType(FloatingActionButton)),
          matchesSemantics(
            hint: variant.hint,
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasTapAction: true,
            isFocusable: true,
            hasFocusAction: true,
          ),
        );
      });

      testWidgets('is greyed out without onPressed', (tester) async {
        final context = await tester.pumpLocalizedWidget(variant.build());

        expect(fab(tester).backgroundColor, context.brand.theme.colors.grey3);
        expect(fab(tester).onPressed, isNull);
      });

      testWidgets('calls onPressed when tapped', (tester) async {
        var pressed = 0;
        await tester.pumpLocalizedWidget(
          variant.build(onPressed: () => pressed++),
        );

        await tester.tap(find.byType(FloatingActionButton));

        expect(pressed, 1);
      });
    });
  }

  testWidgets('custom semantics hint overrides the default', (tester) async {
    await tester.pumpLocalizedWidget(
      CallButton.hangUp(onPressed: () {}, semanticsHint: 'End it'),
    );

    expect(
      tester.getSemantics(find.byType(FloatingActionButton)).hint,
      'End it',
    );
  });
}
