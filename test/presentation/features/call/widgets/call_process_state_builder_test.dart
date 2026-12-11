import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_phone_lib/flutter_phone_lib.dart'
    show AudioRoute, CallSessionState, CallState;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/features/call/widgets/call_process_state_builder.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../../../../test_factory.dart';
import '../../../../utils/widget_test_wrapper.dart';
import '../fakes.dart';

void main() {
  late FakeCallerCubit cubit;
  late List<CallProcessState> builtStates;

  tearDown(() async => cubit.close());

  Future<void> pumpBuilder(
    WidgetTester tester,
    CallProcessState initial, {
    bool includeCallDurationChanges = false,
  }) async {
    cubit = FakeCallerCubit(initial);
    builtStates = [];
    await tester.pumpLocalizedWidget(
      BlocProvider<CallerCubit>.value(
        value: cubit,
        child: includeCallDurationChanges
            ? CallProcessStateBuilder(
                includeCallDurationChanges: true,
                builder: (_, state) {
                  builtStates.add(state);
                  return const SizedBox();
                },
              )
            : CallProcessStateBuilder(
                builder: (_, state) {
                  builtStates.add(state);
                  return const SizedBox();
                },
              ),
      ),
    );
  }

  Future<void> push(WidgetTester tester, CallerState state) async {
    cubit.push(state);
    await tester.pumpAndSettle();
  }

  final call = TestFactory.voipCall(
    remotePartyHeading: 'Jan Jansen',
    duration: 10,
    prettyDuration: '00:10',
  );

  CallSessionState session({
    int duration = 10,
    bool isOnHold = false,
    CallState callState = CallState.connected,
    AudioRoute route = AudioRoute.phone,
    bool isMicrophoneMuted = false,
  }) => TestFactory.callSessionState(
    activeCall: call.copyWith(
      duration: duration,
      prettyDuration: '00:$duration',
      isOnHold: isOnHold,
      state: callState,
    ),
    audioState: TestFactory.audioState(
      currentRoute: route,
      isMicrophoneMuted: isMicrophoneMuted,
    ),
  );

  testWidgets('builds with the current call process state', (tester) async {
    final initial = calling(voip: session());
    await pumpBuilder(tester, initial);

    expect(builtStates, [initial]);
  });

  testWidgets('keeps the last call state when the cubit leaves the call', (
    tester,
  ) async {
    await pumpBuilder(tester, calling(voip: session()));

    await push(tester, const CanCall());

    expect(builtStates, hasLength(1));
  });

  testWidgets('ignores call states without a voip call', (tester) async {
    await pumpBuilder(tester, calling(voip: session()));

    await push(
      tester,
      const StartingCall(origin: CallOrigin.dialer),
    );

    expect(builtStates, hasLength(1));
  });

  group('without duration changes', () {
    testWidgets('does not rebuild when only the duration changes', (
      tester,
    ) async {
      await pumpBuilder(tester, calling(voip: session()));

      await push(tester, calling(voip: session(duration: 11)));
      await push(tester, calling(voip: session(duration: 12)));

      expect(builtStates, hasLength(1));
    });

    testWidgets('rebuilds when the call is put on hold', (tester) async {
      await pumpBuilder(tester, calling(voip: session()));

      await push(tester, calling(voip: session(isOnHold: true)));

      expect(builtStates, hasLength(2));
      expect(builtStates.last.voipCall!.isOnHold, isTrue);
    });

    testWidgets('rebuilds when the call ends', (tester) async {
      await pumpBuilder(tester, calling(voip: session()));

      await push(
        tester,
        finishedCalling(voip: session(callState: CallState.ended)),
      );

      expect(builtStates.last, isA<FinishedCalling>());
    });

    testWidgets('rebuilds when the audio route changes', (tester) async {
      await pumpBuilder(tester, calling(voip: session()));

      await push(tester, calling(voip: session(route: AudioRoute.speaker)));

      expect(builtStates, hasLength(2));
      expect(builtStates.last.audioState!.currentRoute, AudioRoute.speaker);
    });
  });

  testWidgets('rebuilds on every duration change when asked to', (
    tester,
  ) async {
    await pumpBuilder(
      tester,
      calling(voip: session()),
      includeCallDurationChanges: true,
    );

    await push(tester, calling(voip: session(duration: 11)));
    await push(tester, calling(voip: session(duration: 12)));

    expect(builtStates.map((s) => s.voipCall!.prettyDuration), [
      '00:10',
      '00:11',
      '00:12',
    ]);
  });
}
