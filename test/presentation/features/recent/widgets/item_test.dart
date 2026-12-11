import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/call_records/call_record.dart';
import 'package:vialer/data/models/user/client.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/recent/widgets/item.dart';
import 'package:vialer/presentation/features/recent/widgets/popup_menu.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/widget_test_wrapper.dart';
import '../../colltacts/feature_test_utils.dart';

final sparkles = find.byWidgetPredicate(
  (widget) =>
      widget is FaIcon && widget.icon == FontAwesomeIcons.solidSparkles.data,
);

void main() {
  late User user;

  setUp(() async {
    user = TestFactory.user();
    await registerFeatureDependencies(user: user);
  });

  Future<void> alwaysShowCallerName() => dependencyLocator<SettingsRepository>()
      .change(AppSetting.alwaysShowCallerNameInRecents, true);

  void enableAiSummaries() =>
      dependencyLocator<StorageRepository>().user = user.copyWith(
        client: TestFactory.client(
          enabledModules: [Module.summarizeCallTranscriptions],
        ),
      );

  CallParty caller({String? name = 'Jan Jansen'}) => TestFactory.callParty(
    number: TestFactory.mobileNumber,
  ).copyWith(name: name);

  CallParty destination({String? name = 'Piet', String number = '201'}) =>
      TestFactory.callParty(
        number: number,
        type: CallerType.account,
      ).copyWith(name: name);

  group('displayLabel', () {
    test('prefers the name of a matching contact', () {
      final record = TestFactory.callRecord(
        caller: caller(),
      ).withContact(TestFactory.contact(givenName: 'Jan', familyName: 'Bos'));

      expect(record.displayLabel, 'Jan Bos');
    });

    test('shows the number of an outside caller instead of their name', () {
      final record = TestFactory.callRecord(caller: caller());

      expect(record.displayLabel, TestFactory.mobileNumber);
    });

    test('shows the number of an outbound outside call', () {
      final record = TestFactory.callRecord(
        callDirection: Direction.outbound,
        destination: caller(),
      );

      expect(record.displayLabel, TestFactory.mobileNumber);
    });

    test('shows the name of a colleague', () {
      final record = TestFactory.callRecord(
        callType: CallType.colleague,
        caller: caller(name: 'Klaas'),
      );

      expect(record.displayLabel, 'Klaas');
    });

    test('shows the number of a colleague without a name', () {
      final record = TestFactory.callRecord(
        callType: CallType.colleague,
        caller: caller(name: ''),
      );

      expect(record.displayLabel, TestFactory.mobileNumber);
    });

    group('when always showing the caller name', () {
      setUp(alwaysShowCallerName);

      test('shows the name of an inbound outside caller', () {
        final record = TestFactory.callRecord(caller: caller());

        expect(record.displayLabel, 'Jan Jansen');
      });

      test('still shows the number of an outbound call', () {
        final record = TestFactory.callRecord(
          callDirection: Direction.outbound,
          destination: caller(),
        );

        expect(record.displayLabel, TestFactory.mobileNumber);
      });

      test('shows the number when the caller has no name', () {
        expect(
          TestFactory.callRecord(caller: caller(name: '')).displayLabel,
          TestFactory.mobileNumber,
        );
        expect(
          TestFactory.callRecord(caller: caller(name: null)).displayLabel,
          TestFactory.mobileNumber,
        );
      });

      test('still prefers a matching contact', () {
        final record = TestFactory.callRecord(
          caller: caller(),
        ).withContact(TestFactory.contact(givenName: 'Jan', familyName: 'Bos'));

        expect(record.displayLabel, 'Jan Bos');
      });
    });

    group('client calls', () {
      test('shows the contact of the caller for inbound calls', () {
        final record = TestFactory.clientCallRecord(caller: caller())
            .withContact(
              callerContact: TestFactory.contact(
                givenName: 'Caller',
                familyName: 'Contact',
              ),
              destinationContact: TestFactory.contact(
                givenName: 'Destination',
                familyName: 'Contact',
              ),
            );

        expect(record.displayLabel, 'Caller Contact');
      });

      test('shows the contact of the destination for outbound calls', () {
        final record =
            TestFactory.clientCallRecord(
              callDirection: Direction.outbound,
            ).withContact(
              callerContact: TestFactory.contact(
                givenName: 'Caller',
                familyName: 'Contact',
              ),
              destinationContact: TestFactory.contact(
                givenName: 'Destination',
                familyName: 'Contact',
              ),
            );

        expect(record.displayLabel, 'Destination Contact');
      });

      test('shows the number without a contact', () {
        final record = TestFactory.clientCallRecord(caller: caller());

        expect(record.displayLabel, TestFactory.mobileNumber);
      });
    });
  });

  group('renderType', () {
    CallRecordRenderType renderTypeOf({
      CallType callType = CallType.outside,
      Direction direction = Direction.inbound,
      bool answered = true,
      bool didTargetColleague = false,
      bool didTargetLoggedInUser = false,
      bool wasInitiatedByColleague = false,
      bool wasInitiatedByLoggedInUser = false,
    }) => TestFactory.clientCallRecord(
      callType: callType,
      callDirection: direction,
      answered: answered,
      didTargetColleague: didTargetColleague,
      didTargetLoggedInUser: didTargetLoggedInUser,
      wasInitiatedByColleague: wasInitiatedByColleague,
      wasInitiatedByLoggedInUser: wasInitiatedByLoggedInUser,
    ).renderType;

    test('is other for personal calls', () {
      expect(TestFactory.callRecord().renderType, CallRecordRenderType.other);
      expect(
        TestFactory.callRecord().withContact(null).renderType,
        CallRecordRenderType.other,
      );
    });

    test('is internal for calls between colleagues', () {
      expect(
        renderTypeOf(callType: CallType.colleague, didTargetColleague: true),
        CallRecordRenderType.internalCall,
      );
    });

    test('distinguishes who missed an inbound call', () {
      expect(
        renderTypeOf(answered: false, didTargetColleague: true),
        CallRecordRenderType.incomingMissedColleagueCall,
      );
      expect(
        renderTypeOf(answered: false, didTargetLoggedInUser: true),
        CallRecordRenderType.incomingMissedLoggedInUserCall,
      );
      expect(
        renderTypeOf(answered: false),
        CallRecordRenderType.incomingMissedNoColleagueCall,
      );
    });

    test('distinguishes who answered an inbound call', () {
      expect(
        renderTypeOf(didTargetColleague: true),
        CallRecordRenderType.incomingAnsweredColleagueCall,
      );
      expect(
        renderTypeOf(didTargetLoggedInUser: true),
        CallRecordRenderType.incomingAnsweredLoggedInUserCall,
      );
      expect(
        renderTypeOf(),
        CallRecordRenderType.incomingAnsweredNoColleagueCall,
      );
    });

    test('distinguishes who made an outbound call', () {
      expect(
        renderTypeOf(
          direction: Direction.outbound,
          wasInitiatedByColleague: true,
        ),
        CallRecordRenderType.outgoingColleagueCall,
      );
      expect(
        renderTypeOf(
          direction: Direction.outbound,
          wasInitiatedByLoggedInUser: true,
        ),
        CallRecordRenderType.outgoingLoggedInUserCall,
      );
      expect(
        renderTypeOf(direction: Direction.outbound),
        CallRecordRenderType.outgoingNoColleagueCall,
      );
    });

    test('is the same with or without contacts', () {
      final record = TestFactory.clientCallRecord(didTargetColleague: true);

      expect(record.renderType, record.withContact().renderType);
    });

    test('isClientCall is only true for client calls', () {
      expect(TestFactory.callRecord().isClientCall, isFalse);
      expect(TestFactory.callRecord().withContact(null).isClientCall, isFalse);
      expect(TestFactory.clientCallRecord().isClientCall, isTrue);
      expect(TestFactory.clientCallRecord().withContact().isClientCall, isTrue);
    });
  });

  group('RecentCallItem', () {
    final date = DateTime(2026, 3, 4, 10, 30);
    const duration = Duration(minutes: 1, seconds: 5);

    late int callPresses;
    late int copyPresses;
    late int contactChanges;
    late ColltactCubits cubits;

    Future<void> pumpItem(WidgetTester tester, CallRecord callRecord) async {
      callPresses = 0;
      copyPresses = 0;
      contactChanges = 0;
      cubits = ColltactCubits();
      addTearDown(cubits.close);

      await tester.pumpLocalizedWidget(
        cubits.provide(
          RecentCallItem(
            callRecord: callRecord,
            onCallPressed: () => callPresses++,
            onCopyPressed: () => copyPresses++,
            onContactsChanged: () => contactChanges++,
          ),
        ),
      );
    }

    Future<void> openMenu(WidgetTester tester) async {
      await tester.tap(find.byType(PopupMenuButton<RecentCallMenuAction>));
      await tester.pumpAndSettle();
    }

    group('personal calls', () {
      testWidgets('shows an answered inbound call', (tester) async {
        await pumpItem(
          tester,
          TestFactory.callRecord(
            caller: caller(),
            date: date,
            duration: duration,
          ),
        );

        expect(find.text(TestFactory.mobileNumber), findsOneWidget);
        expect(find.text('You answered at 10:30 - 1min 5s'), findsOneWidget);
      });

      testWidgets('shows a missed inbound call', (tester) async {
        await pumpItem(
          tester,
          TestFactory.callRecord(
            caller: caller(),
            date: date,
            answered: false,
          ),
        );

        expect(find.text('You missed this call at 10:30'), findsOneWidget);
      });

      testWidgets('shows an outbound call', (tester) async {
        await pumpItem(
          tester,
          TestFactory.callRecord(
            callDirection: Direction.outbound,
            destination: caller(),
            date: date,
            duration: duration,
          ),
        );

        expect(find.text('You called at 10:30 - 1min 5s'), findsOneWidget);
      });

      testWidgets('shows who answered a call that was answered elsewhere', (
        tester,
      ) async {
        await pumpItem(
          tester,
          TestFactory.callRecord(
            caller: caller(),
            destination: destination(),
            answeredElsewhere: true,
            date: date,
            duration: duration,
          ),
        );

        expect(find.text('Piet '), findsOneWidget);
        expect(find.text('answered at 10:30 - 1min 5s'), findsOneWidget);
      });

      testWidgets('shows the number of whoever answered without a name', (
        tester,
      ) async {
        await pumpItem(
          tester,
          TestFactory.callRecord(
            caller: caller(),
            destination: destination(name: '201'),
            answeredElsewhere: true,
          ),
        );

        expect(find.text('201 '), findsOneWidget);
      });

      testWidgets('shows a missed call from a colleague app account inbound', (
        tester,
      ) async {
        // The API reports calls between a user's own accounts as outbound.
        await pumpItem(
          tester,
          TestFactory.callRecord(
            callType: CallType.colleague,
            callDirection: Direction.outbound,
            answered: false,
            date: date,
            caller: caller(name: 'Klaas'),
            destination: TestFactory.callParty(
              number: '202',
              name: 'Mijn app',
              type: CallerType.app,
            ),
          ),
        );

        expect(find.text('You missed this call at 10:30'), findsOneWidget);
        expect(find.text('Klaas'), findsOneWidget);
      });

      testWidgets('shows an avatar', (tester) async {
        await pumpItem(tester, TestFactory.callRecord());

        expect(find.byType(ListTile), findsOneWidget);
        expect(
          tester.widget<ListTile>(find.byType(ListTile)).leading,
          isNotNull,
        );
      });

      testWidgets('marks calls with an AI summary', (tester) async {
        enableAiSummaries();

        await pumpItem(tester, TestFactory.callRecord(summary: 'Summary'));

        expect(
          sparkles,
          findsOneWidget,
        );
      });

      testWidgets('does not mark summaries without the AI module', (
        tester,
      ) async {
        await pumpItem(tester, TestFactory.callRecord(summary: 'Summary'));

        expect(sparkles, findsNothing);
      });
    });

    group('client calls', () {
      testWidgets('has no avatar', (tester) async {
        await pumpItem(tester, TestFactory.clientCallRecord());

        expect(tester.widget<ListTile>(find.byType(ListTile)).leading, isNull);
      });

      testWidgets('shows a call the user missed', (tester) async {
        await pumpItem(
          tester,
          TestFactory.clientCallRecord(
            answered: false,
            didTargetLoggedInUser: true,
            date: date,
          ),
        );

        expect(find.text('You'), findsOneWidget);
        expect(find.text('missed this call at 10:30'), findsOneWidget);
      });

      testWidgets('shows which colleague answered a call', (tester) async {
        await pumpItem(
          tester,
          TestFactory.clientCallRecord(
            didTargetColleague: true,
            destination: destination(),
            date: date,
            duration: duration,
          ),
        );

        expect(find.text('Piet'), findsOneWidget);
        expect(find.text('picked up at 10:30 - 1min 5s'), findsOneWidget);
      });

      testWidgets('shows which colleague made a call', (tester) async {
        await pumpItem(
          tester,
          TestFactory.clientCallRecord(
            callDirection: Direction.outbound,
            wasInitiatedByColleague: true,
            caller: destination(name: 'Klaas', number: '202'),
            date: date,
            duration: duration,
          ),
        );

        expect(find.text('Klaas'), findsOneWidget);
        expect(find.text('called at 10:30 - 1min 5s'), findsOneWidget);
      });

      testWidgets('shows the number of a colleague without a name', (
        tester,
      ) async {
        await pumpItem(
          tester,
          TestFactory.clientCallRecord(
            didTargetColleague: true,
            destination: destination(name: ''),
          ),
        );

        expect(find.text('201'), findsOneWidget);
      });

      testWidgets('shows an internal call', (tester) async {
        await pumpItem(
          tester,
          TestFactory.clientCallRecord(
            callType: CallType.colleague,
            caller: destination(name: 'Alice'),
            destination: destination(name: 'Bob', number: '202'),
            date: date,
            duration: duration,
          ).withContact(),
        );

        expect(
          find.text('Internal call at 10:30 - 1min 5s'),
          findsOneWidget,
        );
        expect(find.textContaining('Bob (202)'), findsOneWidget);
        expect(find.textContaining('Alice (201)'), findsOneWidget);
      });

      testWidgets('shows only numbers in an internal call without names', (
        tester,
      ) async {
        await pumpItem(
          tester,
          TestFactory.clientCallRecord(
            callType: CallType.colleague,
            caller: destination(name: ''),
            destination: destination(name: null, number: '202'),
          ).withContact(),
        );

        expect(find.textContaining(RegExp(r'202 & 201$')), findsOneWidget);
      });
    });

    group('tapping', () {
      testWidgets('the call calls back', (tester) async {
        await pumpItem(tester, TestFactory.callRecord(caller: caller()));

        await tester.tap(find.text(TestFactory.mobileNumber));

        expect(callPresses, 1);
      });

      testWidgets('copy in the menu copies', (tester) async {
        await pumpItem(tester, TestFactory.callRecord());
        await openMenu(tester);

        await tester.tap(find.text('Copy'));
        await tester.pumpAndSettle();

        expect(copyPresses, 1);
        expect(callPresses, 0);
      });

      testWidgets('call in the menu calls', (tester) async {
        await pumpItem(tester, TestFactory.callRecord());
        await openMenu(tester);

        await tester.tap(find.text('Call'));
        await tester.pumpAndSettle();

        expect(callPresses, 1);
      });
    });

    group('adding as shared contact', () {
      Future<void> addSharedContact(
        WidgetTester tester, {
        required String? name,
      }) async {
        await pumpItem(
          tester,
          TestFactory.callRecord(caller: caller(name: name)),
        );
        await openMenu(tester);
        await tester.tap(find.text('Add as shared contact'));
        await tester.pumpAndSettle();
      }

      String? fieldText(WidgetTester tester, String hint) {
        final field = find.ancestor(
          of: find.text(hint),
          matching: find.byType(TextField),
        );
        return tester.widget<TextField>(field).controller?.text;
      }

      testWidgets('prefills the number and splits the name', (tester) async {
        await addSharedContact(tester, name: 'Jan van der Berg');

        expect(find.text('Add shared contact'), findsOneWidget);
        expect(find.text('Jan'), findsOneWidget);
        expect(find.text('van der Berg'), findsOneWidget);
        expect(find.text(TestFactory.mobileNumber), findsOneWidget);
      });

      testWidgets('prefills a single name as the first name', (tester) async {
        await addSharedContact(tester, name: 'Jan');

        expect(find.text('Jan'), findsOneWidget);
        expect(fieldText(tester, 'Last name'), isEmpty);
      });

      testWidgets('does not prefill a name that is the number', (
        tester,
      ) async {
        await addSharedContact(tester, name: TestFactory.mobileNumber);

        expect(fieldText(tester, 'First name'), isEmpty);
        expect(fieldText(tester, 'Last name'), isEmpty);
      });

      testWidgets('trims surrounding spaces from the name', (tester) async {
        await addSharedContact(tester, name: '  Jan   Jansen ');

        expect(find.text('Jan'), findsOneWidget);
        expect(find.text('Jansen'), findsOneWidget);
      });

      testWidgets('is disabled for anonymous callers', (tester) async {
        await pumpItem(
          tester,
          TestFactory.callRecord(
            caller: TestFactory.callParty(number: 'anonymous', name: ''),
          ),
        );
        await openMenu(tester);

        await tester.tap(find.text('Add as shared contact'));
        await tester.pumpAndSettle();

        expect(find.text('Add shared contact'), findsNothing);
      });
    });

    group('viewing the contact', () {
      testWidgets('opens the contact', (tester) async {
        await pumpItem(
          tester,
          TestFactory.callRecord(
            caller: caller(),
          ).withContact(
            TestFactory.contact(givenName: 'Jan', familyName: 'Bos'),
          ),
        );
        await openMenu(tester);

        await tester.tap(find.text('View contact'));
        await tester.pumpAndSettle();

        expect(find.text('Contacts'), findsOneWidget);
        expect(find.text('Jan Bos'), findsWidgets);
      });

      testWidgets('opens the shared contact it was flattened from', (
        tester,
      ) async {
        final sharedContact = TestFactory.sharedContact(
          id: 'shared-1',
          givenName: 'Piet',
          familyName: 'Jansen',
          companyName: 'Bakkerij',
        );
        dependencyLocator<StorageRepository>().sharedContacts = [
          sharedContact,
        ];
        await pumpItem(
          tester,
          TestFactory.callRecord(caller: caller()).withContact(
            TestFactory.contact(
              identifier: 'shared-1',
              givenName: 'Piet',
              familyName: 'Jansen',
              company: 'Bakkerij',
            ),
          ),
        );
        await openMenu(tester);

        await tester.tap(find.text('View contact'));
        await tester.pumpAndSettle();

        expect(find.text('Piet Jansen (Bakkerij)'), findsOneWidget);
      });
    });

    group('call details', () {
      testWidgets('tracks opening an AI summary', (tester) async {
        enableAiSummaries();
        await pumpItem(tester, TestFactory.callRecord(summary: 'Summary'));
        await openMenu(tester);

        await tester.tap(find.text('Call details'));
        await tester.pumpAndSettle();

        expect(find.text('Summary'), findsOneWidget);
        verify(
          (dependencyLocator<MetricsRepository>() as MockMetricsRepository)
              .track('ai-call-summary-opened', {
                'summary-length': 7,
                'call-direction': 'inbound',
              }),
        ).called(1);
      });

      testWidgets('tracks opening the AI upsell', (tester) async {
        await pumpItem(tester, TestFactory.callRecord());
        await openMenu(tester);

        await tester.tap(find.text('Call details'));
        await tester.pumpAndSettle();

        verify(
          (dependencyLocator<MetricsRepository>() as MockMetricsRepository)
              .track('ai-call-summary-upsell-opened', any),
        ).called(1);
      });
    });
  });

  group('RecentCallHeader', () {
    Future<void> pumpHeader(WidgetTester tester, DateTime date) =>
        tester.pumpLocalizedWidget(
          RecentCallHeader(date: date, child: const Text('child')),
        );

    String formatted(DateTime date) =>
        DateFormat.yMd(Platform.localeName).format(date);

    testWidgets('marks today', (tester) async {
      final now = DateTime.now();

      await pumpHeader(tester, now);

      expect(find.text('Today - ${formatted(now)}'), findsOneWidget);
      expect(find.text('child'), findsOneWidget);
    });

    testWidgets('marks yesterday', (tester) async {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));

      await pumpHeader(tester, yesterday);

      expect(
        find.text('Yesterday - ${formatted(yesterday)}'),
        findsOneWidget,
      );
    });

    testWidgets('shows only the date for older days', (tester) async {
      final date = DateTime(2025, 6, 15, 12);

      await pumpHeader(tester, date);

      expect(find.text(formatted(date)), findsOneWidget);
    });

    testWidgets('shows the local date of a UTC date', (tester) async {
      final date = DateTime.utc(2025, 6, 15, 23, 30);

      await pumpHeader(tester, date);

      expect(find.text(formatted(date.toLocal())), findsOneWidget);
    });
  });
}
