import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_phone_lib/flutter_phone_lib.dart'
    show AudioRoute, BluetoothAudioRoute, Call, CallSessionState;
import 'package:vialer/data/models/feedback/call_problem.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';
import 'package:vialer/presentation/shared/controllers/connectivity_checker/cubit.dart';

import '../../../test_factory.dart';

/// A [CallerCubit] that records what the UI asks of it instead of talking to
/// the phone library, so call states can be pushed directly.
class FakeCallerCubit extends Cubit<CallerState> implements CallerCubit {
  FakeCallerCubit(super.initialState);

  /// Names of the call actions the UI requested, in order.
  final actions = <String>[];
  final dtmf = <String>[];
  final routedAudio = <Object>[];
  final transferTargets = <String>[];
  final ratings = <CallFeedbackResult>[];

  bool requestCallRating = false;

  void push(CallerState state) => emit(state);

  @override
  CallProcessState get processState => state as CallProcessState;

  @override
  Future<void> endVoipCall() async => actions.add('endVoipCall');

  @override
  Future<void> toggleMute() async => actions.add('toggleMute');

  @override
  Future<void> toggleHoldVoipCall() async => actions.add('toggleHoldVoipCall');

  @override
  Future<void> holdVoipCall() async => actions.add('holdVoipCall');

  @override
  Future<void> mergeTransfer() async => actions.add('mergeTransfer');

  @override
  Future<void> launchIOSAudioRoutePicker() async =>
      actions.add('launchIOSAudioRoutePicker');

  @override
  Future<void> beginTransfer(String number) async =>
      transferTargets.add(number);

  @override
  Future<void> sendVoipDtmf(String dtmf) async => this.dtmf.add(dtmf);

  @override
  Future<void> routeAudio(AudioRoute route) async => routedAudio.add(route);

  @override
  Future<void> routeAudioToBluetoothDevice(BluetoothAudioRoute route) async =>
      routedAudio.add(route);

  @override
  bool shouldRequestCallRating() => requestCallRating;

  @override
  Future<void> rateVoipCall({
    required CallFeedbackResult result,
    required Call call,
  }) async => ratings.add(result);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A [ConnectivityCheckerCubit] that never looks at the real connection.
class FakeConnectivityCheckerCubit extends Cubit<ConnectivityState>
    implements ConnectivityCheckerCubit {
  FakeConnectivityCheckerCubit([super.initialState = const Connected()]);

  void push(ConnectivityState state) => emit(state);

  @override
  Future<void> check() async {}
}

CallSessionState _session({Call? call, CallSessionState? voip}) =>
    voip ?? TestFactory.callSessionState(activeCall: call);

Calling calling({Call? call, CallSessionState? voip}) => Calling(
  origin: CallOrigin.dialer,
  voip: _session(call: call, voip: voip),
);

StartingCall startingCall({Call? call}) => StartingCall(
  origin: CallOrigin.dialer,
  voip: _session(call: call),
);

Ringing ringing({Call? call}) => Ringing(voip: _session(call: call));

FinishedCalling finishedCalling({Call? call, CallSessionState? voip}) =>
    FinishedCalling(
      origin: CallOrigin.dialer,
      voip: _session(call: call, voip: voip),
    );

AttendedTransferStarted transferStarted({CallSessionState? voip}) =>
    AttendedTransferStarted(
      origin: CallOrigin.dialer,
      voip: _session(voip: voip),
    );

AttendedTransferComplete transferComplete({CallSessionState? voip}) =>
    AttendedTransferComplete(
      origin: CallOrigin.dialer,
      voip: _session(voip: voip),
    );
