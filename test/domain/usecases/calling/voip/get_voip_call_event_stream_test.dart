import 'dart:async';

import 'package:flutter_phone_lib/flutter_phone_lib.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/voip/get_voip_call_event_stream.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockVoipRepository voip;
  late Completer<bool> hasStarted;
  late StreamController<Event> events;

  setUp(() {
    voip = MockVoipRepository();
    registerMock<VoipRepository>(voip);
    hasStarted = Completer<bool>();
    events = StreamController<Event>.broadcast();
    when(voip.hasStarted).thenAnswer((_) => hasStarted.future);
    when(voip.events).thenAnswer((_) => events.stream);
  });

  tearDown(() => events.close());

  test('forwards the events of the phone library', () async {
    final first = Event.fromJson({
      'type': 'OutgoingCallSetupFailed',
      'reason': 'IN_CALL',
    });
    final second = Event.fromJson({
      'type': 'IncomingCallSetupFailed',
      'reason': 'UNKNOWN',
    });
    hasStarted.complete(true);

    final received = <Event>[];
    final subscription = GetVoipCallEventStreamUseCase()().listen(
      received.add,
    );
    await pumpEventQueue();

    events
      ..add(first)
      ..add(second);
    await pumpEventQueue();

    expect(received, [first, second]);
    await subscription.cancel();
  });

  test('only listens to events once voip has started', () async {
    final subscription = GetVoipCallEventStreamUseCase()().listen((_) {});
    await pumpEventQueue();

    verifyNever(voip.events);

    hasStarted.complete(true);
    await pumpEventQueue();

    verify(voip.events).called(1);
    await subscription.cancel();
  });
}
