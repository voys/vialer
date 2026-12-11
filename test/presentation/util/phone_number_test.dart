import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/presentation/util/phone_number.dart';

import '../../test_factory.dart';
import '../../utils/widget_test_wrapper.dart';

void main() {
  group('phoneNumberSemanticLabel', () {
    test('reads every digit separately', () {
      expect('0612'.phoneNumberSemanticLabel, '0 6 1 2');
    });

    test('leaves out brackets', () {
      expect('(+31)'.phoneNumberSemanticLabel, '+ 3 1');
    });

    test('is empty for an empty string', () {
      expect(''.phoneNumberSemanticLabel, '');
    });
  });

  group('asSemanticsLabelIfPhoneNumber', () {
    test('spells out a phone number', () {
      expect('+3120'.asSemanticsLabelIfPhoneNumber, '+ 3 1 2 0');
    });

    test('keeps text that is not a phone number', () {
      expect('Reception'.asSemanticsLabelIfPhoneNumber, 'Reception');
    });
  });

  group('PhoneNumberText', () {
    testWidgets('spells out the numbers in a Text child', (tester) async {
      await tester.pumpLocalizedWidget(
        const PhoneNumberText(child: Text('Call 0612')),
      );

      expect(find.bySemanticsLabel('Call 0 6 1 2'), findsOneWidget);
    });

    testWidgets('uses content when the child is not a Text', (tester) async {
      await tester.pumpLocalizedWidget(
        const PhoneNumberText(content: '241', child: Icon(Icons.phone)),
      );

      expect(find.bySemanticsLabel('2 4 1'), findsOneWidget);
    });

    testWidgets('shows the child', (tester) async {
      await tester.pumpLocalizedWidget(
        const PhoneNumberText(child: Text('241')),
      );

      expect(find.text('241'), findsOneWidget);
    });
  });

  group('FormattedPhoneNumber.outgoingNumber', () {
    Future<void> pumpOutgoingNumber(
      WidgetTester tester,
      OutgoingNumber outgoingNumber,
    ) => tester.pumpLocalizedWidget(
      Builder(
        builder: (context) => FormattedPhoneNumber.outgoingNumber(
          context,
          outgoingNumber,
          style: null,
        ),
      ),
    );

    testWidgets('groups the country and area code', (tester) async {
      await pumpOutgoingNumber(
        tester,
        TestFactory.outgoingNumber(number: '+31201234567'),
      );

      expect(find.text('(+31) 20 1234567'), findsOneWidget);
    });

    testWidgets('shows Anonymous for a suppressed number', (tester) async {
      await pumpOutgoingNumber(tester, const OutgoingNumber.suppressed());

      expect(find.text('Anonymous'), findsOneWidget);
    });

    testWidgets('reads the formatted number digit by digit', (tester) async {
      await pumpOutgoingNumber(
        tester,
        TestFactory.outgoingNumber(number: '+31201234567'),
      );

      expect(
        find.bySemanticsLabel('+ 3 1 2 0 1 2 3 4 5 6 7'),
        findsOneWidget,
      );
    });
  });
}
