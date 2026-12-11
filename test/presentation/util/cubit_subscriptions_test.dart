import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/presentation/util/cubit_subscriptions.dart';

import '../../utils/dependency_locator.dart';

void main() {
  late EventBus eventBus;

  setUp(() => eventBus = registerEventBus());

  group('onEventUntilCubitClosed', () {
    test('handles events of the given type', () async {
      final cubit = _CounterCubit()..countEvents();

      eventBus
        ..broadcast(_CountEvent())
        ..broadcast(_CountEvent());
      await pumpEventQueue();

      expect(cubit.state, 2);
      await cubit.close();
    });

    test('ignores events of other types', () async {
      final cubit = _CounterCubit()..countEvents();

      eventBus.broadcast(_OtherEvent());
      await pumpEventQueue();

      expect(cubit.state, 0);
      await cubit.close();
    });

    test('stops handling events once the cubit is closed', () async {
      final cubit = _CounterCubit()..countEvents();

      await cubit.close();
      eventBus.broadcast(_CountEvent());
      await pumpEventQueue();

      expect(cubit.state, 0);
      expect(eventBus.hasListener, isFalse);
    });
  });

  group('listenUntilCubitClosed', () {
    test('handles data from the stream', () async {
      final controller = StreamController<int>();
      final cubit = _CounterCubit()..listen(controller.stream);

      controller.add(5);
      await pumpEventQueue();

      expect(cubit.state, 5);
      await cubit.close();
      await controller.close();
    });

    test('cancels the subscription once the cubit is closed', () async {
      final controller = StreamController<int>();
      final cubit = _CounterCubit()..listen(controller.stream);

      await cubit.close();

      expect(controller.hasListener, isFalse);
      await controller.close();
    });
  });

  test('drops states emitted after close instead of throwing', () async {
    final cubit = _CounterCubit();
    await cubit.close();

    expect(() => cubit.set(3), returnsNormally);
    expect(cubit.state, 0);
  });

  test('emits states while open', () async {
    final cubit = _CounterCubit();
    final states = <int>[];
    final subscription = cubit.stream.listen(states.add);

    cubit
      ..set(1)
      ..set(2);
    await pumpEventQueue();

    expect(states, [1, 2]);
    await subscription.cancel();
    await cubit.close();
  });
}

class _CounterCubit extends Cubit<int> with CubitSubscriptions {
  _CounterCubit() : super(0);

  void countEvents() =>
      onEventUntilCubitClosed<_CountEvent>((_) => emit(state + 1));

  void listen(Stream<int> stream) => listenUntilCubitClosed(stream, emit);

  void set(int value) => emit(value);
}

class _CountEvent implements EventBusEvent {}

class _OtherEvent implements EventBusEvent {}
