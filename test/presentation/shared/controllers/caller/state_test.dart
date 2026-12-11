import 'package:flutter_phone_lib/flutter_phone_lib.dart'
    show CallSessionState, CallState;
import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/calling/call_failure_reason.dart';
import 'package:vialer/data/models/calling/call_through/call_through_exception.dart';
import 'package:vialer/presentation/shared/controllers/caller/state.dart';

import '../../../../test_factory.dart';

void main() {
  CallSessionState session({
    CallState state = CallState.connected,
    bool isOnHold = false,
    int duration = 30,
    double currentMos = 4.2,
    bool isMicrophoneMuted = false,
  }) => TestFactory.callSessionState(
    activeCall: TestFactory.voipCall(
      state: state,
      isOnHold: isOnHold,
      duration: duration,
      currentMos: currentMos,
    ),
    audioState: TestFactory.audioState(isMicrophoneMuted: isMicrophoneMuted),
  );

  group('isInCall', () {
    test('is false for states from which a call can be made', () {
      expect(const CanCall().isInCall, isFalse);
      expect(
        const FinishedCalling(origin: CallOrigin.dialer).isInCall,
        isFalse,
      );
      expect(
        const AttendedTransferComplete(origin: CallOrigin.dialer).isInCall,
        isFalse,
      );
      expect(
        const ShowCallThroughConfirmPage(
          destination: TestFactory.mobileNumber,
          origin: CallOrigin.dialer,
        ).isInCall,
        isFalse,
      );
      expect(
        StartingCallFailed.because(
          CallFailureReason.inCall,
          origin: CallOrigin.dialer,
          isVoip: true,
        ).isInCall,
        isFalse,
      );
    });

    test('is true while a call is being set up or ongoing', () {
      expect(const PreparingCall().isInCall, isTrue);
      expect(const NoPermission(dontAskAgain: false).isInCall, isTrue);
      expect(const CallOriginDetermined(CallOrigin.dialer).isInCall, isTrue);
      expect(Ringing(voip: session()).isInCall, isTrue);
      expect(
        const StartingCall(origin: CallOrigin.recents).isInCall,
        isTrue,
      );
      expect(
        const Calling(origin: CallOrigin.recents, voip: null).isInCall,
        isTrue,
      );
    });
  });

  group('CallProcessState', () {
    test('is a VoIP call only when it has a VoIP session', () {
      expect(
        const Calling(origin: CallOrigin.dialer, voip: null).isVoip,
        isFalse,
      );
      expect(
        Calling(origin: CallOrigin.dialer, voip: session()).isVoip,
        isTrue,
      );
    });

    test('exposes the active call and audio state of the session', () {
      final voip = session(isMicrophoneMuted: true);
      final state = Calling(origin: CallOrigin.dialer, voip: voip);

      expect(state.voipCall, voip.activeCall);
      expect(state.audioState, voip.audioState);
      expect(state.isVoipCallMuted, isTrue);
    });

    test('is never muted without a VoIP session', () {
      expect(
        const Calling(origin: CallOrigin.dialer, voip: null).isVoipCallMuted,
        isFalse,
      );
    });

    test('a ringing call always comes in', () {
      final ringing = Ringing(voip: session());

      expect(ringing.origin, CallOrigin.incoming);
      expect(
        ringing.copyWith(origin: CallOrigin.dialer).origin,
        CallOrigin.incoming,
      );
    });

    group('transitions keep the origin', () {
      final voip = session();
      const origin = CallOrigin.colleagues;
      const starting = StartingCall(origin: origin);

      test('calling', () {
        final calling = starting.calling(voip: voip);

        expect(calling, isA<Calling>());
        expect(calling.origin, origin);
        expect(calling.voip, voip);
        expect(calling.isTransferAborted, isFalse);
      });

      test('calling after an aborted transfer', () {
        expect(
          starting.calling(isTransferAborted: true).isTransferAborted,
          isTrue,
        );
      });

      test('finished keeps the session when none is given', () {
        final finished = Calling(origin: origin, voip: voip).finished();

        expect(finished, isA<FinishedCalling>());
        expect(finished.origin, origin);
        expect(finished.voip, voip);
      });

      test('transferStarted', () {
        final transfer = starting.transferStarted(voip: voip);

        expect(transfer, isA<AttendedTransferStarted>());
        expect(transfer.origin, origin);
        expect(transfer.isInTransfer, isTrue);
      });

      test('transferComplete', () {
        final complete = starting.transferComplete(voip: voip);

        expect(complete, isA<AttendedTransferComplete>());
        expect(complete.origin, origin);
        expect(complete.isFinished, isTrue);
        expect(complete.isInTransfer, isTrue);
      });

      test('failed', () {
        final exception = NoMobileNumberException();
        final failed = starting.failed(exception);

        expect(failed, isA<StartingCallFailedWithException>());
        expect(failed.origin, origin);
        expect(
          (failed as StartingCallFailedWithException).exception,
          exception,
        );
      });
    });

    group('isActionable', () {
      test('while connected', () {
        expect(
          Calling(origin: CallOrigin.dialer, voip: session()).isActionable,
          isTrue,
        );
      });

      test('during a call-through call', () {
        expect(
          const Calling(origin: CallOrigin.dialer, voip: null).isActionable,
          isTrue,
        );
      });

      test('not while ringing, starting, failed or finished', () {
        final ringingSession = session(state: CallState.ringing);

        expect(Ringing(voip: ringingSession).isActionable, isFalse);
        expect(
          StartingCall(
            origin: CallOrigin.dialer,
            voip: ringingSession,
          ).isActionable,
          isFalse,
        );
        expect(
          StartingCallFailed.withException(
            NoMobileNumberException(),
            origin: CallOrigin.dialer,
            voip: null,
          ).isActionable,
          isFalse,
        );
        expect(
          FinishedCalling(
            origin: CallOrigin.dialer,
            voip: session(state: CallState.ended),
          ).isActionable,
          isFalse,
        );
      });

      test('during a transfer only when it can be merged', () {
        expect(
          AttendedTransferStarted(
            origin: CallOrigin.dialer,
            voip: session(state: CallState.initializing),
          ).isActionable,
          isFalse,
        );
        expect(
          AttendedTransferStarted(
            origin: CallOrigin.dialer,
            voip: session(state: CallState.initializing, isOnHold: true),
          ).isActionable,
          isTrue,
        );
      });
    });

    group('isMergeable', () {
      test('when the active call is connected', () {
        expect(
          Calling(origin: CallOrigin.dialer, voip: session()).isMergeable,
          isTrue,
        );
      });

      test('when the transfer call is on hold', () {
        expect(
          AttendedTransferStarted(
            origin: CallOrigin.dialer,
            voip: session(state: CallState.initializing, isOnHold: true),
          ).isMergeable,
          isTrue,
        );
      });

      test('not without a VoIP session', () {
        expect(
          const Calling(origin: CallOrigin.dialer, voip: null).isMergeable,
          isFalse,
        );
      });
    });

    group('isInBadQualityCall', () {
      test('when the MOS is below the threshold', () {
        expect(
          Calling(
            origin: CallOrigin.dialer,
            voip: session(currentMos: 1.9),
          ).isInBadQualityCall,
          isTrue,
        );
      });

      test('not at the threshold', () {
        expect(
          Calling(
            origin: CallOrigin.dialer,
            voip: session(currentMos: badCallQualityMosThreshold.toDouble()),
          ).isInBadQualityCall,
          isFalse,
        );
      });

      test('not while the MOS is unknown', () {
        expect(
          Calling(
            origin: CallOrigin.dialer,
            voip: session(currentMos: 0),
          ).isInBadQualityCall,
          isFalse,
        );
      });

      test('not during the first seconds of a call', () {
        expect(
          Calling(
            origin: CallOrigin.dialer,
            voip: session(currentMos: 1, duration: 1),
          ).isInBadQualityCall,
          isFalse,
        );
        expect(
          Calling(
            origin: CallOrigin.dialer,
            voip: session(currentMos: 1, duration: 2),
          ).isInBadQualityCall,
          isTrue,
        );
      });
    });
  });

  group('StartingCallFailedWithReason', () {
    test('is a VoIP failure when it says so or has a VoIP session', () {
      expect(
        const StartingCallFailedWithReason(
          CallFailureReason.inCall,
          origin: CallOrigin.dialer,
        ).isVoip,
        isFalse,
      );
      expect(
        const StartingCallFailedWithReason(
          CallFailureReason.inCall,
          origin: CallOrigin.dialer,
          isVoip: true,
        ).isVoip,
        isTrue,
      );
      expect(
        StartingCallFailedWithReason(
          CallFailureReason.inCall,
          origin: CallOrigin.dialer,
          voip: session(),
        ).isVoip,
        isTrue,
      );
    });

    test('does not accept an unknown reason', () {
      expect(
        () => StartingCallFailed.because(
          CallFailureReason.unknown,
          origin: CallOrigin.dialer,
          isVoip: true,
        ),
        throwsAssertionError,
      );
    });
  });

  group('equality', () {
    test('states with the same values are equal', () {
      expect(
        const StartingCall(origin: CallOrigin.dialer),
        const StartingCall(origin: CallOrigin.dialer),
      );
      expect(
        const NoPermission(dontAskAgain: true),
        const NoPermission(dontAskAgain: true),
      );
    });

    test('states with different values are not equal', () {
      expect(
        const StartingCall(origin: CallOrigin.dialer),
        isNot(const StartingCall(origin: CallOrigin.recents)),
      );
      expect(
        const NoPermission(dontAskAgain: true),
        isNot(const NoPermission(dontAskAgain: false)),
      );
      expect(
        const ShowCallThroughConfirmPage(
          destination: '1',
          origin: CallOrigin.dialer,
        ),
        isNot(
          const ShowCallThroughConfirmPage(
            destination: '2',
            origin: CallOrigin.dialer,
          ),
        ),
      );
    });
  });
}
