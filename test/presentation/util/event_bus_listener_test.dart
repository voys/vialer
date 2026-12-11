import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/event/event_bus.dart';
import 'package:vialer/presentation/util/event_bus_listener.dart';

import '../../utils/dependency_locator.dart';

void main() {
  late EventBus eventBus;

  setUp(() => eventBus = registerEventBus());

  testWidgets('shows its child', (tester) async {
    await tester.pumpWidget(
      EventBusListener<_TestEvent>(
        listener: (_) {},
        child: const Text('Child', textDirection: TextDirection.ltr),
      ),
    );

    expect(find.text('Child'), findsOneWidget);
  });

  testWidgets('calls the listener for events of its type', (tester) async {
    final received = <_TestEvent>[];
    await tester.pumpWidget(
      EventBusListener<_TestEvent>(
        listener: received.add,
        child: const SizedBox(),
      ),
    );

    final event = _TestEvent();
    eventBus
      ..broadcast(event)
      ..broadcast(_OtherEvent());
    await tester.pump();

    expect(received, [event]);
  });

  testWidgets('stops listening once removed from the tree', (tester) async {
    final received = <_TestEvent>[];
    await tester.pumpWidget(
      EventBusListener<_TestEvent>(
        listener: received.add,
        child: const SizedBox(),
      ),
    );

    await tester.pumpWidget(const SizedBox());
    eventBus.broadcast(_TestEvent());
    await tester.pump();

    expect(received, isEmpty);
    expect(eventBus.hasListener, isFalse);
  });

  testWidgets('uses the latest listener after a rebuild', (tester) async {
    final first = <_TestEvent>[];
    final second = <_TestEvent>[];
    Widget build(List<_TestEvent> received) => EventBusListener<_TestEvent>(
      listener: received.add,
      child: const SizedBox(),
    );
    await tester.pumpWidget(build(first));
    await tester.pumpWidget(build(second));

    eventBus.broadcast(_TestEvent());
    await tester.pump();

    expect(first, isEmpty);
    expect(second, hasLength(1));
  });

  testWidgets('rebuildOnEvent rebuilds the listening widget', (tester) async {
    await tester.pumpWidget(const _RebuildCounter());
    expect(find.text('1'), findsOneWidget);

    eventBus.broadcast(_TestEvent());
    await tester.pumpAndSettle();

    expect(find.text('2'), findsOneWidget);
  });
}

class _TestEvent implements EventBusEvent {}

class _OtherEvent implements EventBusEvent {}

class _RebuildCounter extends StatefulWidget {
  const _RebuildCounter();

  @override
  State<_RebuildCounter> createState() => _RebuildCounterState();
}

class _RebuildCounterState extends State<_RebuildCounter> {
  var _builds = 0;

  @override
  Widget build(BuildContext context) {
    _builds++;
    return EventBusListener<_TestEvent>(
      listener: rebuildOnEvent,
      child: Text('$_builds', textDirection: TextDirection.ltr),
    );
  }
}
