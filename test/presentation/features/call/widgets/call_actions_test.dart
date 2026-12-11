import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_phone_lib/flutter_phone_lib.dart'
    show AudioRoute, AudioState, Call, CallState;
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/features/call/widgets/call_actions.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';
import 'package:vialer/presentation/shared/controllers/connectivity_checker/cubit.dart';
import 'package:vialer/presentation/util/pigeon.dart';

import '../../../../test_factory.dart';
import '../../../../utils/widget_test_wrapper.dart';
import '../fakes.dart';

void main() {
  late FakeCallerCubit cubit;
  late int transferPressed;

  setUp(() => transferPressed = 0);

  tearDown(() async => cubit.close());

  Future<void> pumpCallActions(
    WidgetTester tester,
    CallProcessState state,
  ) async {
    cubit = FakeCallerCubit(state);
    await tester.pumpLocalizedWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<CallerCubit>.value(value: cubit),
          BlocProvider<ConnectivityCheckerCubit>(
            create: (_) => FakeConnectivityCheckerCubit(),
          ),
        ],
        child: CallActions(onTransferButtonPressed: () => transferPressed++),
      ),
    );
  }

  Future<void> push(WidgetTester tester, CallerState state) async {
    cubit.push(state);
    await tester.pumpAndSettle();
  }

  /// Lets delayed announcements and holds run, so no timers are left over.
  Future<void> flushTimers(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 1));

  Finder actionButton(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(Column)).first;

  Future<void> tapAction(WidgetTester tester, String label) => tester.tap(
    find.descendant(
      of: actionButton(label),
      matching: find.byType(InkResponse),
    ),
  );

  bool isEnabled(WidgetTester tester, String label) =>
      tester
          .widget<InkResponse>(
            find.descendant(
              of: actionButton(label),
              matching: find.byType(InkResponse),
            ),
          )
          .onTap !=
      null;

  bool isActive(WidgetTester tester, String label) =>
      tester
          .widget<Material>(
            find.descendant(
              of: actionButton(label),
              matching: find.byType(Material),
            ),
          )
          .color!
          .a ==
      1;

  bool hangUpEnabled(WidgetTester tester) =>
      tester
          .widget<FloatingActionButton>(find.byType(FloatingActionButton))
          .onPressed !=
      null;

  Call call({
    CallState state = CallState.connected,
    bool isOnHold = false,
  }) => TestFactory.voipCall(state: state, isOnHold: isOnHold);

  group('during a connected call', () {
    testWidgets('enables every action', (tester) async {
      await pumpCallActions(tester, calling(call: call()));

      for (final label in ['Mute', 'Keypad', 'Speaker', 'Transfer', 'Hold']) {
        expect(isEnabled(tester, label), isTrue, reason: label);
      }
      expect(hangUpEnabled(tester), isTrue);
      expect(find.text('Merge calls'), findsNothing);
    });

    testWidgets('mute toggles the microphone', (tester) async {
      await pumpCallActions(tester, calling(call: call()));

      await tapAction(tester, 'Mute');
      await tester.pump();

      expect(cubit.actions, ['toggleMute']);
      expect(isActive(tester, 'Mute'), isTrue);
    });

    testWidgets('shows mute as active when the microphone is muted', (
      tester,
    ) async {
      await pumpCallActions(
        tester,
        calling(
          voip: TestFactory.callSessionState(
            activeCall: call(),
            audioState: TestFactory.audioState(isMicrophoneMuted: true),
          ),
        ),
      );

      expect(isActive(tester, 'Mute'), isTrue);
    });

    testWidgets('hold toggles the hold', (tester) async {
      await pumpCallActions(tester, calling(call: call()));

      await tapAction(tester, 'Hold');
      await tester.pump();

      expect(cubit.actions, ['toggleHoldVoipCall']);
    });

    testWidgets('transfer notifies the page and puts the call on hold', (
      tester,
    ) async {
      await pumpCallActions(tester, calling(call: call()));

      await tapAction(tester, 'Transfer');
      await tester.pump();

      expect(transferPressed, 1);
      // The hold is delayed so it doesn't stutter the page transition.
      expect(cubit.actions, isEmpty);

      await tester.pump(const Duration(milliseconds: 500));

      expect(cubit.actions, ['holdVoipCall']);
    });

    testWidgets('hang up ends the call', (tester) async {
      await pumpCallActions(tester, calling(call: call()));

      await tester.tap(find.byType(FloatingActionButton));

      expect(cubit.actions, ['endVoipCall']);
    });
  });

  testWidgets('a held call cannot be muted', (tester) async {
    await pumpCallActions(tester, calling(call: call(isOnHold: true)));

    expect(isEnabled(tester, 'Mute'), isFalse);
    expect(isEnabled(tester, 'Hold'), isTrue);
    expect(isActive(tester, 'Hold'), isTrue);
  });

  for (final (description, state) in [
    (
      'while an outgoing call is being set up',
      () => startingCall(call: call(state: CallState.initializing)),
    ),
    (
      'while an outgoing call is ringing',
      () => startingCall(call: call(state: CallState.ringing)),
    ),
    (
      'while an incoming call is ringing',
      () => ringing(call: call(state: CallState.ringing)),
    ),
  ]) {
    testWidgets('transfer and hold are disabled $description', (
      tester,
    ) async {
      await pumpCallActions(tester, state());

      expect(isEnabled(tester, 'Transfer'), isFalse);
      expect(isEnabled(tester, 'Hold'), isFalse);
      expect(isEnabled(tester, 'Mute'), isTrue);
      expect(isEnabled(tester, 'Keypad'), isTrue);
      expect(hangUpEnabled(tester), isTrue);
    });
  }

  testWidgets('disables everything once the call has finished', (
    tester,
  ) async {
    await pumpCallActions(tester, calling(call: call()));

    await push(tester, finishedCalling(call: call(state: CallState.ended)));

    for (final label in ['Mute', 'Keypad', 'Speaker', 'Transfer', 'Hold']) {
      expect(isEnabled(tester, label), isFalse, reason: label);
    }
    expect(hangUpEnabled(tester), isFalse);
  });

  group('during an attended transfer', () {
    AttendedTransferStarted transfer(Call target) => transferStarted(
      voip: TestFactory.callSessionState(
        activeCall: target,
        inactiveCall: call(isOnHold: true),
      ),
    );

    testWidgets('offers to merge once the target answered', (tester) async {
      await pumpCallActions(tester, transfer(call()));

      expect(find.text('Transfer'), findsNothing);
      expect(isEnabled(tester, 'Merge calls'), isTrue);

      await tapAction(tester, 'Merge calls');

      expect(cubit.actions, ['mergeTransfer']);
      expect(transferPressed, 0);
    });

    testWidgets('cannot merge while the target is still ringing', (
      tester,
    ) async {
      await pumpCallActions(tester, transfer(call(state: CallState.ringing)));

      expect(isEnabled(tester, 'Merge calls'), isFalse);
      expect(isEnabled(tester, 'Hold'), isFalse);
    });

    testWidgets('can merge with a target that is on hold', (tester) async {
      await pumpCallActions(
        tester,
        transfer(call(state: CallState.heldByLocal, isOnHold: true)),
      );

      expect(isEnabled(tester, 'Merge calls'), isTrue);
    });
  });

  group('audio route', () {
    CallProcessState withAudio(AudioState audioState) => calling(
      voip: TestFactory.callSessionState(
        activeCall: call(),
        audioState: audioState,
      ),
    );

    group('without bluetooth', () {
      testWidgets('switches from the phone to the speaker', (tester) async {
        await pumpCallActions(tester, withAudio(TestFactory.audioState()));

        expect(isActive(tester, 'Speaker'), isFalse);

        await tapAction(tester, 'Speaker');
        await tester.pump();

        expect(cubit.routedAudio, [AudioRoute.speaker]);
        expect(find.byType(SimpleDialog), findsNothing);
      });

      testWidgets('switches from the speaker back to the phone', (
        tester,
      ) async {
        await pumpCallActions(
          tester,
          withAudio(TestFactory.audioState(currentRoute: AudioRoute.speaker)),
        );

        expect(isActive(tester, 'Speaker'), isTrue);

        await tapAction(tester, 'Speaker');
        await tester.pump();

        expect(cubit.routedAudio, [AudioRoute.phone]);
      });

      testWidgets('shows the speaker as active after switching to it', (
        tester,
      ) async {
        await pumpCallActions(tester, withAudio(TestFactory.audioState()));

        await push(
          tester,
          withAudio(TestFactory.audioState(currentRoute: AudioRoute.speaker)),
        );

        expect(isActive(tester, 'Speaker'), isTrue);
      });
    });

    group('with bluetooth', () {
      AudioState bluetoothAudio({
        AudioRoute currentRoute = AudioRoute.bluetooth,
        String? deviceName,
      }) => TestFactory.audioState(
        currentRoute: currentRoute,
        availableRoutes: const [
          AudioRoute.phone,
          AudioRoute.speaker,
          AudioRoute.bluetooth,
        ],
        bluetoothDeviceName: deviceName,
      );

      for (final (route, deviceName, label) in [
        (AudioRoute.bluetooth, 'Headset', 'Headset'),
        (AudioRoute.bluetooth, null, 'Bluetooth'),
        (AudioRoute.phone, 'Headset', 'Phone'),
        (AudioRoute.speaker, 'Headset', 'Speaker'),
      ]) {
        testWidgets('is labelled "$label" when routed to $route', (
          tester,
        ) async {
          await pumpCallActions(
            tester,
            withAudio(
              bluetoothAudio(currentRoute: route, deviceName: deviceName),
            ),
          );

          expect(find.text(label), findsOneWidget);
          expect(isActive(tester, label), isFalse);
        });
      }

      testWidgets('shows the bluetooth icon when routed to bluetooth', (
        tester,
      ) async {
        await pumpCallActions(
          tester,
          withAudio(bluetoothAudio(deviceName: 'Headset')),
        );

        expect(
          find.descendant(
            of: actionButton('Headset'),
            matching: find.byIcon(FontAwesomeIcons.bluetooth.data),
          ),
          findsOneWidget,
        );
      });

      testWidgets('lets the user pick a route', (tester) async {
        await pumpCallActions(
          tester,
          withAudio(bluetoothAudio(deviceName: 'Headset')),
        );

        await tapAction(tester, 'Headset');
        await tester.pumpAndSettle();

        expect(find.byType(SimpleDialog), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(SimpleDialog),
            matching: find.text('Speaker'),
          ),
        );
        await tester.pumpAndSettle();

        expect(cubit.routedAudio, [AudioRoute.speaker]);
      });

      testWidgets('routes to the picked bluetooth device', (tester) async {
        final headset = TestFactory.bluetoothAudioRoute(name: 'Headset');
        final car = TestFactory.bluetoothAudioRoute(name: 'Car');
        await pumpCallActions(
          tester,
          withAudio(
            TestFactory.audioState(
              currentRoute: AudioRoute.bluetooth,
              availableRoutes: const [AudioRoute.phone, AudioRoute.bluetooth],
              bluetoothDeviceName: 'Headset',
              bluetoothRoutes: [headset, car],
            ),
          ),
        );

        await tapAction(tester, 'Headset');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Car'));
        await tester.pumpAndSettle();

        expect(cubit.routedAudio, [car]);
      });

      testWidgets('does nothing when the picker is dismissed', (tester) async {
        await pumpCallActions(
          tester,
          withAudio(bluetoothAudio(deviceName: 'Headset')),
        );

        await tapAction(tester, 'Headset');
        await tester.pumpAndSettle();
        await tester.tapAt(Offset.zero);
        await tester.pumpAndSettle();

        expect(find.byType(SimpleDialog), findsNothing);
        expect(cubit.routedAudio, isEmpty);
      });
    });
  });

  group('keypad', () {
    setUp(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler(
            'dev.flutter.pigeon.vialer.Tones.playForDigit',
            (_) async => Tones.pigeonChannelCodec.encodeMessage([null]),
          ),
    );

    Future<void> openKeypad(WidgetTester tester) async {
      await pumpCallActions(tester, calling(call: call()));
      await tapAction(tester, 'Keypad');
      await tester.pumpAndSettle();
    }

    Future<void> press(WidgetTester tester, String key) async {
      await tester.tap(find.text(key).first);
      await tester.pump();
    }

    testWidgets('sends each pressed key as a DTMF tone', (tester) async {
      await openKeypad(tester);

      await press(tester, '1');
      await press(tester, '5');
      await press(tester, '#');
      await press(tester, '5');

      expect(cubit.dtmf, ['1', '5', '#', '5']);

      await flushTimers(tester);
    });

    testWidgets('hang up ends the call', (tester) async {
      await openKeypad(tester);

      await tester.tap(find.byType(FloatingActionButton));

      expect(cubit.actions, ['endVoipCall']);

      await flushTimers(tester);
    });

    testWidgets('closing goes back to the call actions', (tester) async {
      await openKeypad(tester);

      await tester.tap(find.byIcon(FontAwesomeIcons.xmark.data));
      await tester.pumpAndSettle();

      expect(find.text('Mute'), findsOneWidget);
      expect(cubit.dtmf, isEmpty);

      await flushTimers(tester);
    });

    testWidgets('keeps the entered digits when reopened', (tester) async {
      await openKeypad(tester);
      await press(tester, '7');
      await tester.tap(find.byIcon(FontAwesomeIcons.xmark.data));
      await tester.pumpAndSettle();

      await tapAction(tester, 'Keypad');
      await tester.pumpAndSettle();
      await press(tester, '8');

      expect(cubit.dtmf, ['7', '8']);

      await flushTimers(tester);
    });
  });
}
