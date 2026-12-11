import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/util/widgets_binding_observer_registrar.dart';

void main() {
  testWidgets('observes app lifecycle changes while mounted', (tester) async {
    final states = <AppLifecycleState>[];
    await tester.pumpWidget(_Observer(states.add));

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

    expect(states, [AppLifecycleState.paused]);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('stops observing once disposed', (tester) async {
    final states = <AppLifecycleState>[];
    await tester.pumpWidget(_Observer(states.add));
    await tester.pumpWidget(const SizedBox());

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

    expect(states, isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });
}

class _Observer extends StatefulWidget {
  const _Observer(this.onChange);

  final ValueChanged<AppLifecycleState> onChange;

  @override
  State<_Observer> createState() => _ObserverState();
}

class _ObserverState extends State<_Observer>
    with WidgetsBindingObserver, WidgetsBindingObserverRegistrar {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      widget.onChange(state);

  @override
  Widget build(BuildContext context) => const SizedBox();
}
