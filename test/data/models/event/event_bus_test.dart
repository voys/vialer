import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/event/event_bus.dart';

import '../../../utils/dependency_locator.dart';

class _EventA implements EventBusEvent {}

class _EventB implements EventBusEvent {}

class _SubEventA extends _EventA {}

void main() {
  test('on only delivers events of the given type', () async {
    final eventBus = registerEventBus();
    final received = <_EventA>[];

    final subscription = eventBus.stream.on<_EventA>(received.add);
    final a = _EventA();
    final subA = _SubEventA();
    eventBus
      ..broadcast(a)
      ..broadcast(_EventB())
      ..broadcast(subA);
    await pumpEventQueue();
    await subscription.cancel();

    expect(received, [a, subA]);
  });

  test('every listener receives a broadcast event', () async {
    final eventBus = registerEventBus();
    var count = 0;

    final first = eventBus.stream.on<_EventB>((_) => count++);
    final second = eventBus.stream.on<EventBusEvent>((_) => count++);
    eventBus.broadcast(_EventB());
    await pumpEventQueue();
    await first.cancel();
    await second.cancel();

    expect(count, 2);
  });

  test('a cancelled listener receives nothing', () async {
    final eventBus = registerEventBus();
    var count = 0;

    final subscription = eventBus.stream.on<_EventA>((_) => count++);
    await subscription.cancel();
    eventBus.broadcast(_EventA());
    await pumpEventQueue();

    expect(count, 0);
  });
}
