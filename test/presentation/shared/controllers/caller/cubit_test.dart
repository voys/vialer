import 'package:flutter_phone_lib/flutter_phone_lib.dart'
    hide AttendedTransferStarted, Reason;
import 'package:flutter_phone_lib/flutter_phone_lib.dart' as fpl;
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/call_failure_reason.dart';
import 'package:vialer/data/models/calling/call_through/call_through_exception.dart';
import 'package:vialer/data/models/feedback/call_problem.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import 'caller_dependencies.dart';

void main() {
  late StorageRepository storage;
  late CallerDependencies dependencies;

  /// Stores a user who can call via VoIP when [voip], otherwise only via
  /// call-through. [onboarded] users start VoIP and listen to call events.
  Future<void> setUpUser({bool voip = true, bool onboarded = true}) async {
    storage = await registerInMemoryStorage(
      user: TestFactory.user(
        appAccount: voip ? TestFactory.appAccount() : null,
      ),
      values: {'has_completed_onboarding': onboarded},
    );
    dependencies = CallerDependencies()..register();
    when(dependencies.voip.hasStarted).thenAnswer((_) async => true);
  }

  Future<CallerCubit> createCubit() async {
    final cubit = CallerCubit();
    await pumpEventQueue();
    return cubit;
  }

  Future<void> sendEvent(Event event) async {
    dependencies.events.add(event);
    await pumpEventQueue();
  }

  CallSessionState session({
    CallDirection direction = CallDirection.outbound,
    CallState state = CallState.connected,
    AudioRoute route = AudioRoute.phone,
    String? bluetoothDeviceName,
    double mos = 4.2,
    AudioStats? audioStats,
  }) => TestFactory.callSessionState(
    activeCall: TestFactory.voipCall(
      direction: direction,
      state: state,
      mos: mos,
      audioStats: audioStats,
    ),
    audioState: TestFactory.audioState(
      currentRoute: route,
      bluetoothDeviceName: bluetoothDeviceName,
    ),
  );

  Map<String, dynamic> trackedProperties(String event) =>
      verify(
            dependencies.metrics.track(event, captureAny),
          ).captured.single
          as Map<String, dynamic>;

  // ignore: invalid_use_of_protected_member
  void emit(CallerCubit cubit, CallerState state) => cubit.emit(state);

  group('when created', () {
    test('can call', () async {
      await setUpUser();
      final cubit = CallerCubit();

      expect(cubit.state, const CanCall());

      await cubit.close();
    });

    test('does nothing before onboarding is completed', () async {
      await setUpUser(onboarded: false);
      final cubit = await createCubit();

      verifyNever(
        dependencies.voip.initializeAndStart(
          user: anyNamed('user'),
          clientConfig: anyNamed('clientConfig'),
          brand: anyNamed('brand'),
          buildInfo: anyNamed('buildInfo'),
        ),
      );
      expect(dependencies.events.hasListener, isFalse);

      await cubit.close();
    });

    test('starts VoIP and listens to call events once onboarded', () async {
      await setUpUser();
      final cubit = await createCubit();

      verify(
        dependencies.voip.initializeAndStart(
          user: anyNamed('user'),
          clientConfig: anyNamed('clientConfig'),
          brand: anyNamed('brand'),
          buildInfo: anyNamed('buildInfo'),
        ),
      ).called(1);
      expect(dependencies.events.hasListener, isTrue);

      await cubit.close();
    });

    test('still listens to call events without VoIP', () async {
      await setUpUser(voip: false);
      final cubit = await createCubit();

      verifyNever(
        dependencies.voip.initializeAndStart(
          user: anyNamed('user'),
          clientConfig: anyNamed('clientConfig'),
          brand: anyNamed('brand'),
          buildInfo: anyNamed('buildInfo'),
        ),
      );
      expect(dependencies.events.hasListener, isTrue);

      await cubit.close();
    });

    test('rings when opened for a ringing incoming call', () async {
      await setUpUser();
      final voip = session(
        direction: CallDirection.inbound,
        state: CallState.ringing,
      );
      when(dependencies.voip.sessionState).thenAnswer((_) async => voip);

      final cubit = await createCubit();

      expect(cubit.state, Ringing(voip: voip));

      await cubit.close();
    });

    test('is calling when opened for an answered incoming call', () async {
      await setUpUser();
      final voip = session(direction: CallDirection.inbound);
      when(dependencies.voip.sessionState).thenAnswer((_) async => voip);

      final cubit = await createCubit();

      expect(cubit.state, Calling(origin: CallOrigin.incoming, voip: voip));

      await cubit.close();
    });

    test('ignores an ended or outgoing call when opened', () async {
      await setUpUser();
      when(dependencies.voip.sessionState).thenAnswer(
        (_) async =>
            session(direction: CallDirection.inbound, state: CallState.ended),
      );
      final first = await createCubit();

      when(dependencies.voip.sessionState).thenAnswer((_) async => session());
      final second = await createCubit();

      expect(first.state, const CanCall());
      expect(second.state, const CanCall());

      await first.close();
      await second.close();
    });

    test('stops listening to call events when closed', () async {
      await setUpUser();
      final cubit = await createCubit();

      await cubit.close();

      expect(dependencies.events.hasListener, isFalse);
    });
  });

  group('call', () {
    test('is ignored while not able to call', () async {
      await setUpUser(onboarded: false);
      final cubit = await createCubit();
      emit(cubit, const PreparingCall());

      await cubit.call(TestFactory.mobileNumber, origin: CallOrigin.dialer);

      expect(cubit.state, const PreparingCall());
      expect(trackedProperties('call-outbound-failed'), {
        'reason': 'invalidCallState',
        'voip': true,
        'message': 'PreparingCall',
      });
      verifyNever(dependencies.voip.call(any));

      await cubit.close();
    });

    test('can call again once the previous call finished', () async {
      await setUpUser(onboarded: false);
      final cubit = await createCubit();
      emit(cubit, const FinishedCalling(origin: CallOrigin.recents));

      await cubit.call(TestFactory.mobileNumber, origin: CallOrigin.dialer);

      verify(dependencies.voip.call(TestFactory.mobileNumber)).called(1);

      await cubit.close();
    });

    group('via call-through', () {
      setUp(() => setUpUser(voip: false, onboarded: false));

      test('asks for confirmation first', () async {
        final cubit = await createCubit();

        await cubit.call(TestFactory.mobileNumber, origin: CallOrigin.recents);

        expect(
          cubit.state,
          const ShowCallThroughConfirmPage(
            destination: TestFactory.mobileNumber,
            origin: CallOrigin.recents,
          ),
        );
        verifyNever(
          dependencies.callThrough(any, any, user: anyNamed('user')),
        );

        await cubit.close();
      });

      test('calls right away once confirmed', () async {
        when(
          dependencies.callThrough.retrieveRegionNumber(
            any,
            user: anyNamed('user'),
          ),
        ).thenAnswer((_) async => '+31201234567');
        final cubit = await createCubit();
        final states = <CallerState>[];
        final subscription = cubit.stream.listen(states.add);

        await cubit.call(
          '+31 (6) 1234-5678',
          origin: CallOrigin.contacts,
          showingConfirmPage: true,
        );
        await pumpEventQueue();

        expect(states, const [
          PreparingCall(),
          StartingCall(origin: CallOrigin.contacts),
          Calling(origin: CallOrigin.contacts, voip: null),
        ]);
        verify(
          dependencies.callThrough(
            '+31 6 12345678',
            '+31201234567',
            user: anyNamed('user'),
          ),
        ).called(1);
        expect(storage.lastDialedNumber, '+31 (6) 1234-5678');

        await subscription.cancel();
        await cubit.close();
      });

      test('calls right away when confirmation is turned off', () async {
        await dependencyLocator<SettingsRepository>().change(
          AppSetting.showDialerConfirmPopup,
          false,
        );
        final cubit = await createCubit();

        await cubit.call(TestFactory.mobileNumber, origin: CallOrigin.dialer);

        expect(cubit.state, isA<Calling>());

        await cubit.close();
      });

      test('tracks the call-through call', () async {
        final cubit = await createCubit();

        await cubit.call(
          TestFactory.mobileNumber,
          origin: CallOrigin.sharedContacts,
          showingConfirmPage: true,
        );
        await pumpEventQueue();

        expect(trackedProperties('call-through-call-started'), {
          'via': 'sharedContact',
          'voip': false,
          'direction': 'outbound',
          'connection': '${ConnectivityType.wifi}',
        });
        verifyNever(
          dependencies.metrics.track('call-outbound-by-user-initiated', any),
        );

        await cubit.close();
      });

      test('fails when the call could not be started', () async {
        final exception = NoMobileNumberException();
        when(
          dependencies.callThrough.retrieveRegionNumber(
            any,
            user: anyNamed('user'),
          ),
        ).thenThrow(exception);
        final cubit = await createCubit();

        await cubit.call(
          TestFactory.mobileNumber,
          origin: CallOrigin.dialer,
          showingConfirmPage: true,
        );

        expect(
          cubit.state,
          StartingCallFailedWithException(
            exception,
            origin: CallOrigin.dialer,
            voip: null,
          ),
        );
        expect(cubit.state.isInCall, isFalse);

        await cubit.close();
      });
    });

    group('via VoIP', () {
      setUp(() => setUpUser(onboarded: false));

      test('starts the call', () async {
        final cubit = await createCubit();
        final states = <CallerState>[];
        final subscription = cubit.stream.listen(states.add);

        await cubit.call('020-(123)4567', origin: CallOrigin.colleagues);

        expect(states, const [
          PreparingCall(),
          CallOriginDetermined(CallOrigin.colleagues),
        ]);
        verify(dependencies.voip.call('0201234567')).called(1);

        await subscription.cancel();
        await cubit.close();
      });

      test('tracks the call', () async {
        final cubit = await createCubit();

        await cubit.call(TestFactory.mobileNumber, origin: CallOrigin.dialer);
        await pumpEventQueue();

        expect(trackedProperties('call-outbound-by-user-initiated'), {
          'via': 'dialer',
          'voip': true,
          'type': 'CallType.standard',
        });
        expect(trackedProperties('voip-call-started'), {
          'via': 'dialer',
          'direction': 'outbound',
          'connection': '${ConnectivityType.wifi}',
        });

        await cubit.close();
      });

      test('tracks a group pickup', () async {
        final cubit = await createCubit();

        await cubit.call('*8', origin: CallOrigin.dialer);

        expect(
          trackedProperties('call-outbound-by-user-initiated')['type'],
          'CallType.pickupGroup',
        );

        await cubit.close();
      });

      test('does not call without microphone permission', () async {
        when(
          dependencies.permissions.requestPermission(Permission.microphone),
        ).thenAnswer((_) async => PermissionStatus.denied);
        final cubit = await createCubit();

        await cubit.call(TestFactory.mobileNumber, origin: CallOrigin.dialer);

        expect(cubit.state, const CanCall());
        expect(
          trackedProperties('call-outbound-failed')['reason'],
          'noMicrophonePermission',
        );
        verifyNever(dependencies.voip.call(any));

        await cubit.close();
      });

      test('does not call without an internet connection', () async {
        when(
          dependencies.connectivity.currentType,
        ).thenAnswer((_) async => ConnectivityType.none);
        final cubit = await createCubit();

        await cubit.call(TestFactory.mobileNumber, origin: CallOrigin.dialer);

        expect(cubit.state, const CanCall());
        expect(
          trackedProperties('call-outbound-failed')['reason'],
          'noConnectivity',
        );
        verifyNever(dependencies.voip.call(any));

        await cubit.close();
      });
    });
  });

  group('VoIP call events', () {
    late CallerCubit cubit;

    setUp(() async {
      await setUpUser();
      cubit = await createCubit();
    });

    tearDown(() => cubit.close());

    test('rings for an incoming call', () async {
      final voip = session(
        direction: CallDirection.inbound,
        state: CallState.ringing,
      );

      await sendEvent(TestFactory.voipEvent(IncomingCallReceived, state: voip));

      expect(cubit.state, Ringing(voip: voip));
      expect(trackedProperties('voip-call-started'), {
        'via': 'incoming',
        'direction': 'inbound',
        'connection': '${ConnectivityType.wifi}',
      });
    });

    test('follows an outgoing call from start to end', () async {
      final ringing = session(state: CallState.ringing);
      final connected = session();
      final ended = session(state: CallState.ended);

      await cubit.call(TestFactory.mobileNumber, origin: CallOrigin.dialer);
      await sendEvent(
        TestFactory.voipEvent(OutgoingCallStarted, state: ringing),
      );
      expect(
        cubit.state,
        StartingCall(origin: CallOrigin.dialer, voip: ringing),
      );

      await sendEvent(TestFactory.voipEvent(CallConnected, state: connected));
      expect(
        cubit.state,
        Calling(origin: CallOrigin.dialer, voip: connected),
      );

      await sendEvent(TestFactory.voipEvent(CallEnded, state: ended));
      expect(
        cubit.state,
        FinishedCalling(origin: CallOrigin.dialer, voip: ended),
      );
      expect(cubit.state.isInCall, isFalse);
    });

    test('updates the session on other call events', () async {
      final connected = session();
      final updated = session(route: AudioRoute.speaker);
      emit(cubit, Calling(origin: CallOrigin.dialer, voip: connected));

      await sendEvent(TestFactory.voipEvent(AudioStateUpdated, state: updated));

      expect(cubit.state, Calling(origin: CallOrigin.dialer, voip: updated));
    });

    test('follows an attended transfer', () async {
      emit(cubit, Calling(origin: CallOrigin.dialer, voip: session()));

      await sendEvent(TestFactory.voipEvent(fpl.AttendedTransferStarted));
      expect(cubit.state, isA<AttendedTransferStarted>());

      await sendEvent(TestFactory.voipEvent(AttendedTransferAborted));
      expect(cubit.state, isA<Calling>());
      expect((cubit.state as Calling).isTransferAborted, isTrue);

      await sendEvent(TestFactory.voipEvent(fpl.AttendedTransferStarted));
      await sendEvent(TestFactory.voipEvent(AttendedTransferEnded));
      expect(cubit.state, isA<AttendedTransferComplete>());
      expect((cubit.state as CallProcessState).origin, CallOrigin.dialer);
    });

    test('stops updating once the call has finished', () async {
      final ended = session(state: CallState.ended);
      emit(cubit, FinishedCalling(origin: CallOrigin.dialer, voip: ended));

      await sendEvent(TestFactory.voipEvent(CallDurationUpdated));
      await sendEvent(TestFactory.voipEvent(CallConnected));

      expect(
        cubit.state,
        FinishedCalling(origin: CallOrigin.dialer, voip: ended),
      );
    });

    test('still rings for a new call after the last one finished', () async {
      emit(
        cubit,
        FinishedCalling(
          origin: CallOrigin.dialer,
          voip: session(state: CallState.ended),
        ),
      );

      await sendEvent(
        TestFactory.voipEvent(
          IncomingCallReceived,
          state: session(direction: CallDirection.inbound),
        ),
      );

      expect(cubit.state, isA<Ringing>());
    });

    test('ignores call events during a call-through call', () async {
      const callThrough = Calling(origin: CallOrigin.dialer, voip: null);
      emit(cubit, callThrough);

      await sendEvent(TestFactory.voipEvent(CallEnded));
      await sendEvent(TestFactory.voipEvent(IncomingCallReceived));

      expect(cubit.state, callThrough);
    });

    group('recovers from missed events', () {
      test('is calling when the call connected unnoticed', () async {
        final connected = session();
        emit(cubit, const CallOriginDetermined(CallOrigin.recents));

        await sendEvent(TestFactory.voipEvent(CallConnected, state: connected));

        expect(
          cubit.state,
          Calling(origin: CallOrigin.recents, voip: connected),
        );
      });

      test('uses an unknown origin when even that is unknown', () async {
        emit(cubit, const PreparingCall());

        await sendEvent(TestFactory.voipEvent(CallDurationUpdated));

        expect((cubit.state as Calling).origin, CallOrigin.unknown);
      });

      test('can call again when the call ended unnoticed', () async {
        emit(cubit, const CallOriginDetermined(CallOrigin.recents));

        await sendEvent(TestFactory.voipEvent(CallEnded));

        expect(cubit.state, const CanCall());
      });

      test('can call again when there is no active call', () async {
        emit(cubit, const PreparingCall());

        await sendEvent(
          TestFactory.voipEvent(
            CallStateUpdated,
            state: TestFactory.idleCallSessionState(),
          ),
        );

        expect(cubit.state, const CanCall());
      });
    });

    group('call setup failures', () {
      test('fails an outgoing call for the given reason', () async {
        emit(cubit, const CallOriginDetermined(CallOrigin.dialer));

        await sendEvent(
          TestFactory.voipCallSetupFailedEvent(
            OutgoingCallSetupFailed,
            reason: fpl.Reason.rejectedByCallKit,
          ),
        );

        expect(
          cubit.state,
          const StartingCallFailedWithReason(
            CallFailureReason.rejectedByCallKit,
            origin: CallOrigin.dialer,
            isVoip: true,
          ),
        );
        expect(
          trackedProperties('call-outbound-failed')['reason'],
          'rejectedByCallKit',
        );
      });

      for (final (reason, expected) in [
        (fpl.Reason.inCall, CallFailureReason.inCall),
        (
          fpl.Reason.rejectedByAndroidTelecomFramework,
          CallFailureReason.rejectedByAndroidTelecomFramework,
        ),
        (fpl.Reason.unableToRegister, CallFailureReason.unableToRegister),
      ]) {
        test('maps ${reason.name} to ${expected.name}', () async {
          emit(cubit, const CallOriginDetermined(CallOrigin.dialer));

          await sendEvent(
            TestFactory.voipCallSetupFailedEvent(
              OutgoingCallSetupFailed,
              reason: reason,
            ),
          );

          expect(
            (cubit.state as StartingCallFailedWithReason).reason,
            expected,
          );
        });
      }

      test('can call again after a setup failure', () async {
        emit(cubit, const CallOriginDetermined(CallOrigin.dialer));
        await sendEvent(
          TestFactory.voipCallSetupFailedEvent(OutgoingCallSetupFailed),
        );

        await cubit.call(TestFactory.mobileNumber, origin: CallOrigin.dialer);

        verify(dependencies.voip.call(TestFactory.mobileNumber)).called(1);
      });
    });

    test('tracks how the call went once it ended', () async {
      emit(cubit, Calling(origin: CallOrigin.dialer, voip: session()));

      await sendEvent(
        TestFactory.voipEvent(CallConnected, state: session(mos: 3.1)),
      );
      await sendEvent(
        TestFactory.voipEvent(
          AudioStateUpdated,
          state: session(
            route: AudioRoute.bluetooth,
            bluetoothDeviceName: 'Headset',
          ),
        ),
      );
      await sendEvent(
        TestFactory.voipEvent(
          AudioStateUpdated,
          state: session(route: AudioRoute.speaker, mos: 0),
        ),
      );
      await sendEvent(
        TestFactory.voipEvent(
          CallEnded,
          state: session(state: CallState.ended, mos: 0),
        ),
      );

      final properties = trackedProperties('voip-call-ended');
      expect(properties['direction'], 'outbound');
      expect(properties['bluetooth-used'], isTrue);
      expect(properties['speaker-used'], isTrue);
      expect(properties['bluetooth-device-list'], 'Headset');
      expect(properties['bluetooth-device-count'], 1);
      expect(properties['mos'], 4.2);
    });

    test('tracks the call quality from the last audio stats', () async {
      emit(cubit, Calling(origin: CallOrigin.dialer, voip: session()));

      await sendEvent(TestFactory.voipEvent(CallConnected));
      final update = TestFactory.voipEvent(
        AudioStateUpdated,
        state: session(
          audioStats: const AudioStats(
            incomingLossRate: 12,
            incomingLateRate: 1,
            outgoingLossRate: 2,
            roundTripDelay: 0.1,
          ),
        ),
      );
      TestFactory.withSustainedQuality(
        (update as CallSessionEvent).state!.activeCall!,
        ConnectionQuality.poor,
      );
      await sendEvent(update);
      await sendEvent(
        TestFactory.voipEvent(
          CallEnded,
          state: session(state: CallState.ended),
        ),
      );

      final properties = trackedProperties('voip-call-ended');
      expect(properties['sustained-incoming-connection-quality'], 'poor');
      expect(properties['incoming-loss-rate'], 12.0);
    });

    test('counts an ended call towards the app rating survey', () async {
      emit(cubit, Calling(origin: CallOrigin.dialer, voip: session()));

      await sendEvent(TestFactory.voipEvent(CallEnded));

      expect(storage.appRatingSurveyActionCount, 1);
    });
  });

  group('notifyCanCall', () {
    late CallerCubit cubit;

    setUp(() async {
      await setUpUser(onboarded: false);
      cubit = await createCubit();
    });

    tearDown(() => cubit.close());

    test('finishes a call-through call', () {
      emit(cubit, const Calling(origin: CallOrigin.dialer, voip: null));

      cubit.notifyCanCall();

      expect(
        cubit.state,
        const FinishedCalling(origin: CallOrigin.dialer),
      );
    });

    test('leaves a VoIP call alone', () {
      final calling = Calling(origin: CallOrigin.dialer, voip: session());
      emit(cubit, calling);

      cubit.notifyCanCall();

      expect(cubit.state, calling);
    });

    test('can call again after a cancelled call-through call', () {
      emit(
        cubit,
        const ShowCallThroughConfirmPage(
          destination: TestFactory.mobileNumber,
          origin: CallOrigin.dialer,
        ),
      );

      cubit.notifyCanCall();

      expect(cubit.state, const CanCall());
    });

    test('keeps asking for permission when it was missing', () {
      emit(cubit, const NoPermission(dontAskAgain: false));

      cubit.notifyCanCall();

      expect(cubit.state, const NoPermission(dontAskAgain: false));
    });
  });

  group('requestPermission', () {
    late CallerCubit cubit;

    setUp(() async {
      await setUpUser(onboarded: false);
      cubit = await createCubit();
    });

    tearDown(() => cubit.close());

    void stubPhonePermission(PermissionStatus status) => when(
      dependencies.permissions.requestPermission(Permission.phone),
    ).thenAnswer((_) async => status);

    test('can call once granted', () async {
      emit(cubit, const NoPermission(dontAskAgain: false));
      stubPhonePermission(PermissionStatus.granted);

      await cubit.requestPermission();

      expect(cubit.state, const CanCall());
    });

    test('has no permission when denied', () async {
      stubPhonePermission(PermissionStatus.denied);

      await cubit.requestPermission();

      expect(cubit.state, const NoPermission(dontAskAgain: false));
    });

    test('stops asking when permanently denied', () async {
      stubPhonePermission(PermissionStatus.permanentlyDenied);

      await cubit.requestPermission();

      expect(cubit.state, const NoPermission(dontAskAgain: true));
    });

    test('does not interrupt an ongoing call', () async {
      const calling = Calling(origin: CallOrigin.dialer, voip: null);
      emit(cubit, calling);
      stubPhonePermission(PermissionStatus.denied);

      await cubit.requestPermission();

      expect(cubit.state, calling);
    });
  });

  group('during a VoIP call', () {
    late CallerCubit cubit;

    setUp(() async {
      await setUpUser(onboarded: false);
      cubit = await createCubit();
    });

    tearDown(() => cubit.close());

    test('answers only with microphone permission', () async {
      await cubit.answerVoipCall();
      verify(dependencies.voip.answerCall()).called(1);

      when(
        dependencies.permissions.requestPermission(Permission.microphone),
      ).thenAnswer((_) async => PermissionStatus.permanentlyDenied);
      await cubit.answerVoipCall();
      verifyNever(dependencies.voip.answerCall());
    });

    test('passes call actions on to the phone library', () async {
      final bluetooth = TestFactory.bluetoothAudioRoute(name: 'Headset');

      await cubit.toggleMute();
      await cubit.toggleHoldVoipCall();
      await cubit.holdVoipCall();
      await cubit.sendVoipDtmf('5');
      await cubit.beginTransfer('201');
      await cubit.mergeTransfer();
      await cubit.routeAudio(AudioRoute.speaker);
      await cubit.routeAudioToBluetoothDevice(bluetooth);
      await cubit.endVoipCall();

      verifyInOrder([
        dependencies.voip.toggleMute(),
        dependencies.voip.toggleHold(),
        dependencies.voip.hold(),
        dependencies.voip.sendDtmf('5'),
        dependencies.voip.beginTransfer('201'),
        dependencies.voip.mergeTransferCalls(),
        dependencies.voip.routeAudio(AudioRoute.speaker),
        dependencies.voip.routeAudioToBluetoothDevice(bluetooth),
        dependencies.voip.endCall(),
      ]);
    });

    test('opens the app settings', () async {
      await cubit.openAppSettings();

      verify(dependencies.permissions.openAppSettings()).called(1);
    });

    test('rates the call with what was used during it', () async {
      final call = TestFactory.voipCall(duration: 61);

      await cubit.rateVoipCall(
        result: CallFeedbackResult.fresh().copyWith(rating: 4),
        call: call,
      );

      final properties = trackedProperties('voip-call-rated');
      expect(properties['rating'], 4);
      expect(properties['duration'], 61);
      expect(properties['direction'], 'outbound');
      expect(properties['problem'], isFalse);
    });
  });

  group('shouldRequestCallRating', () {
    late CallerCubit cubit;

    setUp(() async {
      await setUpUser(onboarded: false);
      cubit = await createCubit();
    });

    tearDown(() => cubit.close());

    test('asks at most once a week', () {
      final asked = List.generate(
        200,
        (_) => cubit.shouldRequestCallRating(),
      ).where((asked) => asked);

      expect(asked, hasLength(1));
      expect(
        DateTime.now().difference(storage.lastCallRatingAskedTime!),
        lessThan(const Duration(minutes: 1)),
      );
    });

    test('asks again once a week has passed', () {
      storage.lastCallRatingAskedTime = DateTime.now().subtract(
        const Duration(days: 7, minutes: 1),
      );

      expect(
        List.generate(200, (_) => cubit.shouldRequestCallRating()),
        contains(true),
      );
    });

    test('does not ask within a week of asking', () {
      final lastAsked = DateTime.now().subtract(const Duration(days: 6));
      storage.lastCallRatingAskedTime = lastAsked;

      expect(
        List.generate(200, (_) => cubit.shouldRequestCallRating()),
        everyElement(isFalse),
      );
      expect(
        storage.lastCallRatingAskedTime!.isAtSameMomentAs(lastAsked),
        isTrue,
      );
    });
  });
}
