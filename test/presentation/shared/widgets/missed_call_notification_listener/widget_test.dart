import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/presentation/shared/widgets/missed_call_notification_listener/widget.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';
import '../../../../utils/widget_test_wrapper.dart';

void main() {
  late StreamController<bool> presses;
  late int pressedCount;

  setUp(() {
    pressedCount = 0;
    presses = StreamController<bool>.broadcast();
    final voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
    when(voip.missedCallNotificationPresses).thenAnswer((_) => presses.stream);
  });

  tearDown(() => presses.close());

  Future<void> pumpListener(WidgetTester tester) => tester.pumpLocalizedWidget(
    MissedCallNotificationPressedListener(
      onMissedCallNotificationPressed: () => pressedCount++,
      child: const Text('child'),
    ),
  );

  testWidgets('shows its child', (tester) async {
    await pumpListener(tester);

    expect(find.text('child'), findsOneWidget);
  });

  testWidgets('does not call back before the notification is pressed', (
    tester,
  ) async {
    await pumpListener(tester);

    expect(pressedCount, 0);
  });

  testWidgets('calls back when the notification is pressed', (tester) async {
    await pumpListener(tester);

    presses.add(true);
    await tester.pump();

    expect(pressedCount, 1);
  });

  testWidgets('stops listening once removed', (tester) async {
    await pumpListener(tester);

    await tester.pumpWidget(const SizedBox());

    expect(presses.hasListener, isFalse);
  });
}
