import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/colltacts/colltact.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/presentation/features/colltacts/widgets/colltact_list/subtitle.dart';

import '../../../../../test_factory.dart';
import '../../../../../utils/widget_test_wrapper.dart';

void main() {
  Future<void> pumpSubtitle(
    WidgetTester tester,
    Colltact colltact, {
    bool colleaguesUpToDate = true,
  }) => tester.pumpLocalizedWidget(
    ColltactSubtitle(colltact, colleaguesUpToDate: colleaguesUpToDate),
  );

  group('contact', () {
    testWidgets('shows the only phone number', (tester) async {
      await pumpSubtitle(
        tester,
        Colltact.contact(
          TestFactory.contact(
            phoneNumbers: [TestFactory.item(value: TestFactory.mobileNumber)],
          ),
        ),
      );

      expect(find.text(TestFactory.mobileNumber), findsOneWidget);
    });

    testWidgets('shows the only email address', (tester) async {
      await pumpSubtitle(
        tester,
        Colltact.contact(
          TestFactory.contact(
            phoneNumbers: [],
            emails: [TestFactory.item(value: 'jan@example.com')],
          ),
        ),
      );

      expect(find.text('jan@example.com'), findsOneWidget);
    });

    testWidgets('shows no number without numbers or emails', (tester) async {
      await pumpSubtitle(
        tester,
        Colltact.contact(TestFactory.contact(phoneNumbers: [])),
      );

      expect(find.text('No number'), findsOneWidget);
    });

    testWidgets('counts multiple phone numbers', (tester) async {
      await pumpSubtitle(
        tester,
        Colltact.contact(
          TestFactory.contact(
            phoneNumbers: [TestFactory.item(), TestFactory.item()],
          ),
        ),
      );

      expect(find.text('2 numbers'), findsOneWidget);
    });

    testWidgets('counts multiple emails', (tester) async {
      await pumpSubtitle(
        tester,
        Colltact.contact(
          TestFactory.contact(
            phoneNumbers: [],
            emails: [TestFactory.item(), TestFactory.item()],
          ),
        ),
      );

      expect(find.text('2 emails'), findsOneWidget);
    });

    testWidgets('counts both numbers and emails', (tester) async {
      await pumpSubtitle(
        tester,
        Colltact.contact(
          TestFactory.contact(
            phoneNumbers: [TestFactory.item()],
            emails: [TestFactory.item()],
          ),
        ),
      );

      expect(find.text('1 number & 1 email'), findsOneWidget);
    });
  });

  group('colleague', () {
    ConnectedColleague colleague({
      ColleagueAvailabilityStatus? status,
      List<ColleagueContext> context = const [],
      ColleagueDestinationType type = ColleagueDestinationType.voipAccount,
    }) => TestFactory.colleague(
      status: status,
      context: context,
      destination: ColleagueDestination(number: '201', type: type),
    );

    testWidgets('shows the number and availability', (tester) async {
      await pumpSubtitle(
        tester,
        Colltact.colleague(
          colleague(status: ColleagueAvailabilityStatus.busy),
        ),
      );

      expect(find.text('201 - Busy'), findsOneWidget);
    });

    testWidgets('prefers what the colleague is doing over availability', (
      tester,
    ) async {
      await pumpSubtitle(
        tester,
        Colltact.colleague(
          colleague(
            status: ColleagueAvailabilityStatus.available,
            context: const [ColleagueContext.ringing()],
          ),
        ),
      );

      expect(find.text('201 - Being called'), findsOneWidget);
    });

    testWidgets('shows available for an app user with unknown status', (
      tester,
    ) async {
      await pumpSubtitle(
        tester,
        Colltact.colleague(
          colleague(
            status: ColleagueAvailabilityStatus.unknown,
            type: ColleagueDestinationType.app,
          ),
        ),
      );

      expect(find.text('201 - Available'), findsOneWidget);
    });

    testWidgets('shows only the number without a status', (tester) async {
      await pumpSubtitle(tester, Colltact.colleague(colleague()));

      expect(find.text('201'), findsOneWidget);
    });

    testWidgets('shows only the status without a number', (tester) async {
      await pumpSubtitle(
        tester,
        Colltact.colleague(
          colleague(
            status: ColleagueAvailabilityStatus.offline,
          ).copyWith(destination: null),
        ),
      );

      expect(find.text('Offline'), findsOneWidget);
    });

    testWidgets('shows that the status is outdated when not up to date', (
      tester,
    ) async {
      await pumpSubtitle(
        tester,
        Colltact.colleague(
          colleague(status: ColleagueAvailabilityStatus.busy),
        ),
        colleaguesUpToDate: false,
      );

      expect(find.textContaining('Busy'), findsNothing);
      expect(find.text('201 - Retrieving status'), findsOneWidget);
    });

    testWidgets('shows the number of an unconnected voip account', (
      tester,
    ) async {
      await pumpSubtitle(
        tester,
        Colltact.colleague(TestFactory.unconnectedVoipAccount(number: '305')),
      );

      expect(find.text('305'), findsOneWidget);
    });
  });

  group('shared contact', () {
    testWidgets('shows the only phone number', (tester) async {
      await pumpSubtitle(
        tester,
        Colltact.sharedContact(
          TestFactory.sharedContact(
            phoneNumbers: [
              TestFactory.sharedContactPhoneNumber(
                phoneNumberFlat: TestFactory.mobileNumber,
              ),
            ],
          ),
        ),
      );

      expect(find.text(TestFactory.mobileNumber), findsOneWidget);
    });

    testWidgets('counts multiple phone numbers', (tester) async {
      await pumpSubtitle(
        tester,
        Colltact.sharedContact(
          TestFactory.sharedContact(
            phoneNumbers: [
              TestFactory.sharedContactPhoneNumber(),
              TestFactory.sharedContactPhoneNumber(),
              TestFactory.sharedContactPhoneNumber(),
            ],
          ),
        ),
      );

      expect(find.text('3 numbers'), findsOneWidget);
    });

    testWidgets('shows no number without phone numbers', (tester) async {
      await pumpSubtitle(
        tester,
        Colltact.sharedContact(TestFactory.sharedContact(phoneNumbers: [])),
      );

      expect(find.text('No number'), findsOneWidget);
    });
  });
}
