import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/presentation/shared/controllers/connectivity_checker/cubit.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockConnectivityRepository connectivity;
  late StreamController<ConnectivityType> statusStream;

  setUp(() {
    statusStream = StreamController<ConnectivityType>.broadcast();
    connectivity = MockConnectivityRepository();
    registerMock<ConnectivityRepository>(connectivity);
    when(connectivity.statusStream).thenAnswer((_) => statusStream.stream);
    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.wifi);
  });

  tearDown(() => statusStream.close());

  test('starts out connected', () async {
    final cubit = ConnectivityCheckerCubit();

    expect(cubit.state, const Connected());

    await cubit.close();
  });

  for (final type in [ConnectivityType.wifi, ConnectivityType.mobile]) {
    test('is connected when the current type is ${type.name}', () async {
      when(connectivity.currentType).thenAnswer((_) async => type);

      final cubit = ConnectivityCheckerCubit();
      await pumpEventQueue();

      expect(cubit.state, const Connected());

      await cubit.close();
    });
  }

  test('is disconnected when the current type is none', () async {
    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.none);

    final cubit = ConnectivityCheckerCubit();
    await pumpEventQueue();

    expect(cubit.state, const Disconnected());

    await cubit.close();
  });

  test('follows changes on the connectivity stream', () async {
    final cubit = ConnectivityCheckerCubit();
    await pumpEventQueue();

    final states = <ConnectivityState>[];
    final subscription = cubit.stream.listen(states.add);

    statusStream
      ..add(ConnectivityType.none)
      ..add(ConnectivityType.mobile)
      ..add(ConnectivityType.none);
    await pumpEventQueue();

    expect(states, const [Disconnected(), Connected(), Disconnected()]);

    await subscription.cancel();
    await cubit.close();
  });

  test('check re-reads the current connectivity type', () async {
    final cubit = ConnectivityCheckerCubit();
    await pumpEventQueue();

    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.none);
    await cubit.check();

    expect(cubit.state, const Disconnected());

    await cubit.close();
  });

  test('stops listening to the connectivity stream when closed', () async {
    final cubit = ConnectivityCheckerCubit();
    await pumpEventQueue();

    expect(statusStream.hasListener, isTrue);

    await cubit.close();

    expect(statusStream.hasListener, isFalse);
  });
}
