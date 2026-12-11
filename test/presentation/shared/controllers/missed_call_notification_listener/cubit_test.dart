import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/presentation/shared/controllers/missed_call_notification_listener/cubit.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late StreamController<bool> presses;

  setUp(() {
    presses = StreamController<bool>.broadcast();
    final voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
    when(voip.missedCallNotificationPresses).thenAnswer((_) => presses.stream);
  });

  tearDown(() => presses.close());

  test('starts out not pressed', () async {
    final cubit = MissedCallNotificationPressedListenerCubit();

    expect(cubit.state, const MissedCallNotificationNotPressed());

    await cubit.close();
  });

  test('reports a press of the notification', () async {
    final cubit = MissedCallNotificationPressedListenerCubit();
    final states = <MissedCallNotificationPressedListenerState>[];
    cubit.stream.listen(states.add);

    presses.add(true);
    await pumpEventQueue();

    expect(states, contains(const MissedCallNotificationPressed()));

    await cubit.close();
  });

  test('treats any press event as a press, whatever its value', () async {
    final cubit = MissedCallNotificationPressedListenerCubit();
    final states = <MissedCallNotificationPressedListenerState>[];
    cubit.stream.listen(states.add);

    presses.add(false);
    await pumpEventQueue();

    expect(states, contains(const MissedCallNotificationPressed()));

    await cubit.close();
  });

  test('stops listening when closed', () async {
    final cubit = MissedCallNotificationPressedListenerCubit();

    expect(presses.hasListener, isTrue);

    await cubit.close();

    expect(presses.hasListener, isFalse);
  });
}
