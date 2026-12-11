import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/call_records/call_record.dart';
import 'package:vialer/data/models/user/client.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/recent/widgets/call_details_bottom_sheet.dart';

import '../../../../test_factory.dart';
import '../../../../utils/widget_test_wrapper.dart';
import '../../colltacts/feature_test_utils.dart';

void main() {
  late User user;

  setUp(() async {
    user = TestFactory.user();
    await registerFeatureDependencies(user: user);
  });

  void enableAiSummaries() =>
      dependencyLocator<StorageRepository>().user = user.copyWith(
        client: TestFactory.client(
          enabledModules: [Module.summarizeCallTranscriptions],
        ),
      );

  Future<void> pumpSheet(WidgetTester tester, CallRecord callRecord) => tester
      .pumpLocalizedWidget(CallDetailsBottomSheet(callRecord: callRecord));

  final caller = TestFactory.callParty(
    number: TestFactory.mobileNumber,
    name: 'Jan Jansen',
  );
  final destination = TestFactory.callParty(
    number: '201',
    name: 'Piet',
    type: CallerType.account,
  );

  testWidgets('shows who the call was with and its id', (tester) async {
    await pumpSheet(
      tester,
      TestFactory.callRecord(id: 'call-1', caller: caller),
    );

    expect(find.text('Call with ${TestFactory.mobileNumber}'), findsOneWidget);
    expect(find.text('Call ID: call-1'), findsOneWidget);
  });

  testWidgets('shows the number below a contact name', (tester) async {
    await pumpSheet(
      tester,
      TestFactory.callRecord(caller: caller).withContact(
        TestFactory.contact(givenName: 'Jan', familyName: 'Bos'),
      ),
    );

    expect(find.text('Call with Jan Bos'), findsOneWidget);
    expect(find.text(TestFactory.mobileNumber), findsOneWidget);
  });

  testWidgets('shows who called and who answered elsewhere', (tester) async {
    await pumpSheet(
      tester,
      TestFactory.callRecord(
        caller: caller,
        destination: destination,
        answeredElsewhere: true,
      ),
    );

    expect(find.text('Call from'), findsOneWidget);
    expect(
      find.text('Jan Jansen (${TestFactory.mobileNumber})'),
      findsOneWidget,
    );
    expect(find.text('Answered by'), findsOneWidget);
    expect(find.text('Piet (201)'), findsOneWidget);
  });

  testWidgets('shows no call parties for an outbound call', (tester) async {
    await pumpSheet(
      tester,
      TestFactory.callRecord(
        callDirection: Direction.outbound,
        destination: caller,
      ),
    );

    expect(find.text('Call from'), findsNothing);
    expect(find.text('Answered by'), findsNothing);
  });

  testWidgets('shows both colleagues of an internal client call', (
    tester,
  ) async {
    await pumpSheet(
      tester,
      TestFactory.clientCallRecord(
        callType: CallType.colleague,
        caller: TestFactory.callParty(number: '202', name: 'Alice'),
        destination: destination,
      ),
    );

    expect(find.text('Alice (202) & Piet (201)'), findsOneWidget);
  });

  testWidgets('shows the AI summary with the module enabled', (tester) async {
    enableAiSummaries();

    await pumpSheet(tester, TestFactory.callRecord(summary: 'A summary'));

    expect(find.text('A summary'), findsOneWidget);
    expect(find.textContaining('Intelligence'), findsNothing);
  });

  testWidgets('explains a missing summary with the module enabled', (
    tester,
  ) async {
    enableAiSummaries();

    await pumpSheet(tester, TestFactory.callRecord());

    expect(
      find.textContaining('A call summary isn’t available at the moment.'),
      findsOneWidget,
    );
  });

  testWidgets('offers the AI module without it', (tester) async {
    await pumpSheet(tester, TestFactory.callRecord(summary: 'A summary'));

    expect(find.text('A summary'), findsNothing);
    expect(find.text('Enable Vialer Intelligence'), findsOneWidget);
  });
}
