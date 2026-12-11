import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/features/call/widgets/call_transfer_bar.dart';

import '../../../../test_factory.dart';
import '../../../../utils/widget_test_wrapper.dart';

void main() {
  String richText(WidgetTester tester) =>
      tester.widget<RichText>(find.byType(RichText).last).text.toPlainText();

  testWidgets('CallTransferBar shows its text', (tester) async {
    await tester.pumpLocalizedWidget(
      const CallTransferBar(text: Text('Transferring')),
    );

    expect(find.text('Transferring'), findsOneWidget);
  });

  group('CallTransferInProgressBar', () {
    testWidgets('shows the held call with its duration', (tester) async {
      await tester.pumpLocalizedWidget(
        CallTransferInProgressBar(
          inactiveCall: TestFactory.voipCall(
            remotePartyHeading: 'Jan Jansen',
            prettyDuration: '01:23',
            isOnHold: true,
          ),
        ),
      );

      expect(richText(tester), 'Jan Jansen - 01:23 - Call on hold');
    });

    testWidgets('says the call ended when it is no longer on hold', (
      tester,
    ) async {
      await tester.pumpLocalizedWidget(
        CallTransferInProgressBar(
          inactiveCall: TestFactory.voipCall(
            remotePartyHeading: 'Jan Jansen',
            prettyDuration: '00:05',
          ),
        ),
      );

      expect(richText(tester), 'Jan Jansen - 00:05 - Call ended');
    });
  });
}
