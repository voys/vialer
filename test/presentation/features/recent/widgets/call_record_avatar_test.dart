import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/call_records/call_record.dart';
import 'package:vialer/presentation/features/recent/widgets/call_record_avatar.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../../../../utils/widget_test_wrapper.dart';

void main() {
  setUp(() async => registerInMemoryStorage(user: TestFactory.user()));

  testWidgets('shows the fallback when the call party has no name', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(
      CallRecordAvatar(
        TestFactory.callRecord(
          caller: TestFactory.callParty(name: ''),
        ),
      ),
    );

    expect(find.text('#'), findsOneWidget);
  });

  testWidgets('shows initials instead of the fallback for a named colleague', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(
      CallRecordAvatar(
        TestFactory.callRecord(
          callType: CallType.colleague,
          caller: TestFactory.callParty(
            name: 'Jan Jansen',
          ),
        ),
      ),
    );

    expect(find.text('#'), findsNothing);
  });

  testWidgets('shows the fallback for a named outside caller', (tester) async {
    // Dial-plans can set any caller name, so only the number is trusted.
    await tester.pumpLocalizedWidget(
      CallRecordAvatar(
        TestFactory.callRecord(
          caller: TestFactory.callParty(name: 'Jan Jansen'),
        ),
      ),
    );

    expect(find.text('#'), findsOneWidget);
  });

  testWidgets('shows initials for a call with a matching contact', (
    tester,
  ) async {
    await tester.pumpLocalizedWidget(
      CallRecordAvatar(
        TestFactory.callRecord().withContact(
          TestFactory.contact(givenName: 'Jan', familyName: 'Bos'),
        ),
      ),
    );

    expect(find.text('#'), findsNothing);
  });
}
