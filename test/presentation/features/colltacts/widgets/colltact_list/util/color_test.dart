import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/features/colltacts/widgets/colltact_list/util/color.dart';
import 'package:vialer/presentation/util/color.dart';

import '../../../../../../test_factory.dart';
import '../../../../../../utils/widget_test_wrapper.dart';

void main() {
  late BuildContext context;

  Future<void> pump(WidgetTester tester) async =>
      context = await tester.pumpLocalizedWidget(const SizedBox());

  group('contact', () {
    testWidgets('is based on the first phone number', (tester) async {
      await pump(tester);
      final contact = TestFactory.contact(
        phoneNumbers: [
          TestFactory.item(value: TestFactory.mobileNumber),
          TestFactory.item(),
        ],
      );

      expect(
        contact.calculateColor(context),
        calculateColorForPhoneNumber(context, TestFactory.mobileNumber),
      );
    });

    testWidgets('has a color without phone numbers', (tester) async {
      await pump(tester);
      final contact = TestFactory.contact(phoneNumbers: []);

      expect(
        contact.calculateColor(context),
        calculateColorForPhoneNumber(context, '0'),
      );
    });
  });

  group('shared contact', () {
    testWidgets('is based on the whole internal number', (tester) async {
      await pump(tester);
      final sharedContact = TestFactory.sharedContact(
        phoneNumbers: [
          TestFactory.sharedContactPhoneNumber(phoneNumberFlat: '201'),
        ],
      );

      expect(
        sharedContact.calculateColor(context),
        calculateColorForPhoneNumber(context, '201'),
      );
    });

    testWidgets('ignores the country code of external numbers', (
      tester,
    ) async {
      await pump(tester);
      final sharedContact = TestFactory.sharedContact(
        phoneNumbers: [
          TestFactory.sharedContactPhoneNumber(
            phoneNumberFlat: TestFactory.mobileNumber,
          ),
        ],
      );

      expect(
        sharedContact.calculateColor(context),
        calculateColorForPhoneNumber(context, '12345678'),
      );
    });

    testWidgets('has a color without phone numbers', (tester) async {
      await pump(tester);
      final sharedContact = TestFactory.sharedContact(phoneNumbers: []);

      expect(
        sharedContact.calculateColor(context),
        calculateColorForPhoneNumber(context, '0'),
      );
    });
  });
}
