import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_phone_lib/flutter_phone_lib.dart'
    show AudioStats, Call, CallState, ConnectionQuality;
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/presentation/features/call/call_page.dart';
import 'package:vialer/presentation/features/call/widgets/call_button.dart';
import 'package:vialer/presentation/features/call/widgets/call_feedback/call_feedback.dart';
import 'package:vialer/presentation/features/call/widgets/call_header_container.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';
import '../../../utils/widget_test_wrapper.dart';
import 'fakes.dart';

void main() {
  late FakeCallerCubit cubit;
  late MockMetricsRepository metrics;

  final call = TestFactory.voipCall(
    remotePartyHeading: 'Jan Jansen',
    remotePartySubheading: TestFactory.mobileNumber,
    prettyDuration: '00:42',
    duration: 42,
  );
  final endedCall = call.copyWith(state: CallState.ended);

  /// A new [call] update that PhoneLib judged as poor, a copy of [from]
  /// so [call] itself is left alone.
  Call poor({Call? from, int duration = 43}) =>
      TestFactory.withSustainedQuality(
        (from ?? call).copyWith(duration: duration),
        ConnectionQuality.poor,
      );

  setUp(() async {
    await registerInMemoryStorage(user: TestFactory.user());
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
  });

  tearDown(() async => cubit.close());

  final callPage = find.byType(CallPage);
  const warning = 'Your internet connection is not optimal';

  Future<void> openCallPage(
    WidgetTester tester,
    CallProcessState state, {
    Size size = const Size(390, 844),
  }) async {
    // A phone sized screen, so the warning fits below the call actions.
    tester.view
      ..physicalSize = size * 3
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    cubit = FakeCallerCubit(state);
    await tester.pumpLocalizedWidget(const Text('Home'));
    unawaited(
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider<CallerCubit>.value(
            value: cubit,
            child: const CallPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// States reach listeners asynchronously, so give them a frame to land.
  Future<void> push(WidgetTester tester, CallerState state) async {
    cubit.push(state);
    await tester.pump();
    await tester.pump();
  }

  Future<void> rate(WidgetTester tester, int stars) async {
    await tester.tap(
      find.byIcon(FontAwesomeIcons.solidStar.data).at(stars - 1),
    );
    await tester.pump();
  }

  group('header', () {
    testWidgets('shows who is called and the call duration', (tester) async {
      await openCallPage(tester, calling(call: call));

      expect(find.text('Jan Jansen'), findsOneWidget);
      expect(find.text(TestFactory.mobileNumber), findsOneWidget);
      expect(find.text('00:42'), findsOneWidget);
    });

    testWidgets('says calling while the call is being set up', (
      tester,
    ) async {
      await openCallPage(
        tester,
        startingCall(call: call.copyWith(state: CallState.ringing)),
      );

      expect(find.text('Calling'), findsOneWidget);
      expect(find.text('00:42'), findsNothing);
    });

    testWidgets('updates the duration as the call goes on', (tester) async {
      await openCallPage(tester, calling(call: call));

      await push(
        tester,
        calling(call: call.copyWith(duration: 43, prettyDuration: '00:43')),
      );

      expect(find.text('00:43'), findsOneWidget);
    });

    testWidgets('says the call ended once it finished', (tester) async {
      await openCallPage(tester, calling(call: call));

      await push(tester, finishedCalling(call: endedCall));

      expect(find.text('Call ended'), findsOneWidget);

      await tester.pumpAndSettle(const Duration(seconds: 2));
    });
  });

  group('during an attended transfer', () {
    testWidgets('shows the call that is on hold', (tester) async {
      final target = TestFactory.voipCall(remotePartyHeading: 'Piet Pieters');
      await openCallPage(
        tester,
        transferStarted(
          voip: TestFactory.callSessionState(
            activeCall: target,
            inactiveCall: call.copyWith(isOnHold: true),
          ),
        ),
      );

      expect(find.text('Piet Pieters'), findsOneWidget);
      expect(
        find.text('Jan Jansen - 00:42 - Call on hold', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Merge calls'), findsOneWidget);
    });

    testWidgets('shows no transfer bar without a call on hold', (
      tester,
    ) async {
      await openCallPage(tester, transferStarted());

      expect(
        find.textContaining('Call on hold', findRichText: true),
        findsNothing,
      );
    });
  });

  group('closing the call screen', () {
    testWidgets('happens right away when opened after the call ended', (
      tester,
    ) async {
      await openCallPage(tester, finishedCalling(call: endedCall));
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(callPage, findsNothing);
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('happens 2 seconds after the call ended', (tester) async {
      await openCallPage(tester, calling(call: call));

      await push(tester, finishedCalling(call: endedCall));
      await tester.pump(const Duration(milliseconds: 1900));

      expect(callPage, findsOneWidget);

      await tester.pumpAndSettle();

      expect(callPage, findsNothing);
    });

    testWidgets('is cancelled when a new call starts in time', (
      tester,
    ) async {
      await openCallPage(tester, calling(call: call));

      await push(tester, finishedCalling(call: endedCall));
      await tester.pump(const Duration(seconds: 1));
      await push(tester, calling(call: TestFactory.voipCall()));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      expect(callPage, findsOneWidget);
    });

    testWidgets('happens when the app is backgrounded after the call', (
      tester,
    ) async {
      await openCallPage(tester, calling(call: call));
      cubit.push(finishedCalling(call: endedCall));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      // Frames only run again once the app is back.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(callPage, findsNothing);

      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('does not happen when backgrounded during a call', (
      tester,
    ) async {
      await openCallPage(tester, calling(call: call));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();

      expect(callPage, findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
  });

  group('call rating', () {
    testWidgets('is requested a second after the call ended', (tester) async {
      await openCallPage(tester, calling(call: call));
      cubit.requestCallRating = true;

      await push(tester, finishedCalling(call: endedCall));
      expect(find.byType(CallFeedback), findsNothing);

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(find.byType(CallFeedback), findsOneWidget);
      // The rating keeps the call screen open.
      await tester.pump(const Duration(seconds: 3));
      expect(callPage, findsOneWidget);

      await rate(tester, 5);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));

      expect(cubit.ratings.single.rating, 5);
      expect(find.byType(CallFeedback), findsNothing);
      expect(callPage, findsNothing);
    });

    testWidgets('submits negative feedback once the problem is known', (
      tester,
    ) async {
      await openCallPage(tester, calling(call: call));
      cubit.requestCallRating = true;
      await push(tester, finishedCalling(call: endedCall));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      await rate(tester, 1);
      expect(cubit.ratings, isEmpty);

      await tester.tap(find.text('The call ended unexpectedly'));
      await tester.pump();

      expect(cubit.ratings.single.rating, 1);

      await tester.pumpAndSettle(const Duration(seconds: 3));
      expect(callPage, findsNothing);
    });

    testWidgets('is not requested when not due', (tester) async {
      await openCallPage(tester, calling(call: call));

      await push(tester, finishedCalling(call: endedCall));
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(CallFeedback), findsNothing);

      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('is not requested for a call that never got going', (
      tester,
    ) async {
      await openCallPage(tester, calling(call: call));
      cubit.requestCallRating = true;

      await push(
        tester,
        finishedCalling(call: endedCall.copyWith(duration: 0)),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(CallFeedback), findsNothing);

      await tester.pumpAndSettle(const Duration(seconds: 1));
    });
  });

  testWidgets('hang up button stays on screen on a small phone', (
    tester,
  ) async {
    // Taller than the smallest phones, as the test font is wider and wraps.
    const size = Size(320, 620);
    await openCallPage(tester, calling(call: call), size: size);

    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.byType(CallButton)).bottom,
      lessThanOrEqualTo(size.height),
    );
  });

  group('poor connection warning', () {
    void verifyWarningTracked(int times) => verify(
      metrics.track(
        'ongoing-call-connectivity-warning-shown',
        argThat(containsPair('call-id', call.callId)),
      ),
    ).called(times);

    testWidgets('shows as soon as the quality is poor and hides when it '
        'is not', (tester) async {
      await openCallPage(tester, calling(call: call));

      await push(tester, calling(call: poor()));
      await tester.pumpAndSettle();

      expect(find.text(warning).hitTestable(), findsOneWidget);
      verify(
        metrics.track(
          'ongoing-call-connectivity-warning-shown',
          argThat(
            containsPair('sustained-connection-quality', 'poor'),
          ),
        ),
      ).called(1);

      await push(tester, calling(call: call.copyWith(duration: 44)));
      await tester.pumpAndSettle();

      expect(find.text(warning).hitTestable(), findsNothing);
    });

    testWidgets('is tracked once each time it appears', (tester) async {
      await openCallPage(tester, calling(call: call));

      await push(tester, calling(call: poor()));
      await push(tester, calling(call: poor(duration: 44)));
      await push(tester, calling(call: poor(duration: 45)));
      await tester.pumpAndSettle();

      verifyWarningTracked(1);

      await push(tester, calling(call: call.copyWith(duration: 46)));
      await push(tester, calling(call: poor(duration: 47)));
      await tester.pumpAndSettle();

      expect(find.text(warning).hitTestable(), findsOneWidget);
      verifyWarningTracked(1);
    });

    testWidgets('does not show on a call that is not poor', (tester) async {
      await openCallPage(tester, calling(call: call));

      await push(
        tester,
        calling(
          call: TestFactory.withSustainedQuality(
            call.copyWith(duration: 43),
            ConnectionQuality.fair,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(warning).hitTestable(), findsNothing);
      verifyNever(
        metrics.track('ongoing-call-connectivity-warning-shown', any),
      );
    });

    testWidgets('does not move the call buttons', (tester) async {
      await openCallPage(tester, calling(call: call));
      final muteButton = find.byIcon(FontAwesomeIcons.microphoneSlash.data);
      final header = find.byType(CallHeaderContainer);
      final buttonBefore = tester.getRect(muteButton);
      final headerBefore = tester.getRect(header);

      await push(tester, calling(call: poor()));
      await tester.pumpAndSettle();

      expect(find.text(warning).hitTestable(), findsOneWidget);
      expect(tester.getRect(muteButton), buttonBefore);
      expect(tester.getRect(header), headerBefore);
    });

    testWidgets('is removed when the call ends', (tester) async {
      await openCallPage(tester, calling(call: call));
      await push(tester, calling(call: poor()));
      await tester.pumpAndSettle();

      await push(tester, finishedCalling(call: poor(from: endedCall)));
      await tester.pumpAndSettle();

      expect(find.text(warning).hitTestable(), findsNothing);

      await tester.pumpAndSettle(const Duration(seconds: 2));
    });
  });

  group('connection details', () {
    const packetLoss = 'Incoming packet loss';

    final callWithStats = call.copyWith(
      audioStats: const AudioStats(
        incomingLossRate: 12.4,
        incomingLateRate: 1.6,
        outgoingLossRate: 0.4,
        roundTripDelay: 0.32,
      ),
    );

    void verifyOpenedFrom(String source) => verify(
      metrics.track(
        'ongoing-call-connection-details-opened',
        argThat(
          allOf(
            containsPair('call-id', call.callId),
            containsPair('source', source),
          ),
        ),
      ),
    ).called(1);

    testWidgets('open from the warning, with it repeated above the stats', (
      tester,
    ) async {
      await openCallPage(tester, calling(call: callWithStats));
      await push(tester, calling(call: poor(from: callWithStats)));
      await tester.pumpAndSettle();

      await tester.tap(find.text(warning));
      await tester.pumpAndSettle();

      expect(find.text(warning), findsNWidgets(2));
      expect(find.text(packetLoss), findsOneWidget);
      expect(find.text('12.40 %'), findsOneWidget);
      expect(find.text('320 ms'), findsOneWidget);
      expect(find.text('poor'), findsNWidgets(2));
      expect(find.text('good'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Connection quality')), findsOne);
      expect(find.bySemanticsLabel(RegExp('Incoming audio quality')), findsOne);
      expect(find.bySemanticsLabel(RegExp('Outgoing audio quality')), findsOne);
      verifyOpenedFrom('warning');
    });

    testWidgets('open from the call duration, without the warning', (
      tester,
    ) async {
      await openCallPage(tester, calling(call: callWithStats));

      await tester.tap(find.text('00:42'));
      await tester.pumpAndSettle();

      expect(find.text(packetLoss), findsOneWidget);
      expect(find.text(warning).hitTestable(), findsNothing);
      verifyOpenedFrom('duration');
    });

    testWidgets('show a dash for stats there are none of yet', (
      tester,
    ) async {
      await openCallPage(tester, calling(call: call));

      await tester.tap(find.text('00:42'));
      await tester.pumpAndSettle();

      expect(find.text('-'), findsNWidgets(4));
    });

    testWidgets('follow the call as it goes on', (tester) async {
      await openCallPage(tester, calling(call: callWithStats));
      await tester.tap(find.text('00:42'));
      await tester.pumpAndSettle();

      await push(
        tester,
        calling(
          call: callWithStats.copyWith(
            duration: 43,
            audioStats: const AudioStats(
              incomingLossRate: 3,
              incomingLateRate: 0,
              outgoingLossRate: 0,
              roundTripDelay: 0.1,
            ),
          ),
        ),
      );

      expect(find.text('12.40 %'), findsNothing);
      expect(find.text('3.00 %'), findsOneWidget);
    });

    testWidgets('close when the call ends', (tester) async {
      await openCallPage(tester, calling(call: callWithStats));
      await tester.tap(find.text('00:42'));
      await tester.pumpAndSettle();

      await push(tester, finishedCalling(call: endedCall));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text(packetLoss), findsNothing);

      await tester.pumpAndSettle(const Duration(seconds: 2));
    });
  });
}
