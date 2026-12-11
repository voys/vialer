import 'package:flutter_phone_lib/flutter_phone_lib.dart'
    show AudioRoute, AudioState, BluetoothAudioRoute;
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/features/call/widgets/audio_route_picker.dart';

import '../../../../test_factory.dart';
import '../../../../utils/widget_test_wrapper.dart';

void main() {
  final check = find.byIcon(FontAwesomeIcons.check.data);

  Finder option(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(Row));

  /// Shows the picker as a dialog, like the call screen does, and returns
  /// what it was popped with.
  Future<Future<Object?>> showPicker(
    WidgetTester tester,
    AudioState audioState,
  ) async {
    final context = await tester.pumpLocalizedWidget(const SizedBox());
    final result = showDialog<Object>(
      context: context,
      builder: (_) => AudioRoutePicker(audioState: audioState),
    );
    await tester.pumpAndSettle();
    return result;
  }

  group('with a single bluetooth device', () {
    testWidgets('offers phone, speaker and bluetooth', (tester) async {
      await showPicker(
        tester,
        TestFactory.audioState(bluetoothDeviceName: 'Headset'),
      );

      expect(find.text('Phone'), findsOneWidget);
      expect(find.text('Speaker'), findsOneWidget);
      expect(find.text('Bluetooth (Headset)'), findsOneWidget);
    });

    testWidgets('just says bluetooth without a device name', (tester) async {
      await showPicker(tester, TestFactory.audioState());

      expect(find.text('Bluetooth'), findsOneWidget);
    });

    for (final (route, label) in [
      (AudioRoute.phone, 'Phone'),
      (AudioRoute.speaker, 'Speaker'),
      (AudioRoute.bluetooth, 'Bluetooth'),
    ]) {
      testWidgets('checks only $label when it is the current route', (
        tester,
      ) async {
        await showPicker(tester, TestFactory.audioState(currentRoute: route));

        expect(check, findsOneWidget);
        expect(
          find.descendant(of: option(label), matching: check),
          findsOneWidget,
        );
      });

      testWidgets('returns $route when $label is tapped', (tester) async {
        final result = await showPicker(tester, TestFactory.audioState());

        await tester.tap(find.text(label));
        await tester.pumpAndSettle();

        expect(await result, route);
      });
    }
  });

  group('with multiple bluetooth devices', () {
    final headset = TestFactory.bluetoothAudioRoute(name: 'Headset');
    final car = TestFactory.bluetoothAudioRoute(name: 'Car');

    testWidgets('lists every device by name instead of "Bluetooth"', (
      tester,
    ) async {
      await showPicker(
        tester,
        TestFactory.audioState(bluetoothRoutes: [headset, car]),
      );

      expect(find.text('Headset'), findsOneWidget);
      expect(find.text('Car'), findsOneWidget);
      expect(find.text('Bluetooth'), findsNothing);
    });

    testWidgets('checks the device that is in use', (tester) async {
      await showPicker(
        tester,
        TestFactory.audioState(
          currentRoute: AudioRoute.bluetooth,
          bluetoothDeviceName: 'Car',
          bluetoothRoutes: [headset, car],
        ),
      );

      expect(check, findsOneWidget);
      expect(
        find.descendant(of: option('Car'), matching: check),
        findsOneWidget,
      );
    });

    testWidgets('returns the tapped device', (tester) async {
      final result = await showPicker(
        tester,
        TestFactory.audioState(bluetoothRoutes: [headset, car]),
      );

      await tester.tap(find.text('Car'));
      await tester.pumpAndSettle();

      expect(await result, isA<BluetoothAudioRoute>());
      expect(await result, car);
    });

    testWidgets('capitalises device names', (tester) async {
      await showPicker(
        tester,
        TestFactory.audioState(
          bluetoothRoutes: [
            TestFactory.bluetoothAudioRoute(name: 'jabra'),
            car,
          ],
        ),
      );

      expect(find.text('Jabra'), findsOneWidget);
    });
  });
}
