import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/presentation/features/dialer/controllers/cubit.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import 'cubit_test.mocks.dart';

@GenerateNiceMocks([MockSpec<CallerCubit>()])
void main() {
  late MockStorageRepository storage;
  late MockCallerCubit caller;

  setUp(() {
    storage = MockStorageRepository();
    registerMock<StorageRepository>(storage);
    caller = MockCallerCubit();
  });

  DialerCubit createCubit() {
    final cubit = DialerCubit(caller);
    addTearDown(cubit.close);
    return cubit;
  }

  test('starts with the last dialed number', () {
    when(storage.lastDialedNumber).thenReturn(TestFactory.mobileNumber);

    expect(createCubit().state.lastCalledDestination, TestFactory.mobileNumber);
  });

  test('starts without a destination when nothing was dialed before', () {
    expect(createCubit().state.lastCalledDestination, isNull);
  });

  group('call', () {
    test('calls the destination from the dialer', () async {
      await createCubit().call(TestFactory.mobileNumber);

      verify(
        caller.call(TestFactory.mobileNumber, origin: CallOrigin.dialer),
      ).called(1);
    });

    test(
      'fills in the latest dialed number instead of calling when empty',
      () async {
        final cubit = createCubit()..clearLastCalledDestination();
        when(storage.lastDialedNumber).thenReturn(TestFactory.mobileNumber);

        await cubit.call('');

        expect(cubit.state.lastCalledDestination, TestFactory.mobileNumber);
        verifyNever(caller.call(any, origin: anyNamed('origin')));
      },
    );

    test('offers the latest dialed number when called empty', () async {
      when(storage.lastDialedNumber).thenReturn(TestFactory.mobileNumber);
      final cubit = createCubit();
      final states = <DialerState>[];
      cubit.stream.listen(states.add);

      await cubit.call('');
      await pumpEventQueue();

      expect(states.last.lastCalledDestination, TestFactory.mobileNumber);
    });
  });

  test('clearLastCalledDestination removes the destination', () {
    when(storage.lastDialedNumber).thenReturn(TestFactory.mobileNumber);

    final cubit = createCubit()..clearLastCalledDestination();

    expect(cubit.state.lastCalledDestination, isNull);
  });
}
