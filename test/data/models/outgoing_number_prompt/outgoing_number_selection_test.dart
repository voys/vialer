import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/outgoing_number_prompt/outgoing_number_selection.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/calling/outgoing_number/outgoing_numbers.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';

import '../../../mocks.dart';
import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  final current = TestFactory.outgoingNumber(number: '+31201111111');
  final other = TestFactory.outgoingNumber(number: '+31202222222');

  late StorageRepository storage;
  late MockMetricsRepository metrics;
  late MockOutgoingNumbersRepository outgoingNumbers;
  late ProviderContainer container;

  setUp(() async {
    storage = await registerInMemoryStorage(
      user: TestFactory.user(
        client: TestFactory.client(outgoingNumbers: [current, other]),
      ),
    );
    await dependencyLocator<SettingsRepository>().change(
      CallSetting.outgoingNumber,
      current,
    );
    metrics = MockMetricsRepository();
    outgoingNumbers = MockOutgoingNumbersRepository();
    registerMock<MetricsRepository>(metrics);
    registerMock<OutgoingNumbersRepository>(outgoingNumbers);
    registerMock<AuthRepository>(MockAuthRepository());
    registerEventBus();
    container = ProviderContainer();
  });

  tearDown(() => container.dispose());

  OutgoingNumberSelection notifier() =>
      container.read(outgoingNumberSelectionProvider.notifier);

  OutgoingNumberSelectorState state() =>
      container.read(outgoingNumberSelectionProvider);

  test('starts ready with the client numbers and the current number', () {
    storage
      ..recentOutgoingNumbers = [other]
      ..doNotShowOutgoingNumberSelector = true;

    final ready = state() as Ready;

    expect(ready.outgoingNumbers, [current, other]);
    expect(ready.recentOutgoingNumbers, [other]);
    expect(ready.currentOutgoingNumber, current);
    expect(ready.doNotShowAgain, isTrue);
  });

  test('doNotShowAgain is stored and reflected in the state', () {
    notifier().doNotShowAgain(true);

    expect(storage.doNotShowOutgoingNumberSelector, isTrue);
    expect(state().doNotShowAgain, isTrue);
  });

  test('choosing the current number changes nothing remotely', () async {
    expect(await notifier().changeOutgoingNumber(number: current), isTrue);

    verify(metrics.track('outgoing-number-prompt-current-used')).called(1);
    verifyNever(
      outgoingNumbers.changeOutgoingNumber(
        user: anyNamed('user'),
        number: anyNamed('number'),
      ),
    );
    expect(state(), isA<Ready>());
  });

  test('changes to another number and ends ready', () async {
    when(
      outgoingNumbers.changeOutgoingNumber(
        user: anyNamed('user'),
        number: other.number,
      ),
    ).thenAnswer((_) async => true);
    final states = <OutgoingNumberSelectorState>[];
    container.listen(
      outgoingNumberSelectionProvider,
      (_, next) => states.add(next),
    );

    expect(await notifier().changeOutgoingNumber(number: other), isTrue);

    expect(states.first, isA<Updating>());
    expect(states.last, isA<Ready>());
    verify(
      metrics.track('outgoing-number-prompt-number-changed', {
        'success': true,
        'doNotShowAgain': false,
      }),
    ).called(1);
  });

  test('ends failed when changing the number fails', () async {
    when(
      outgoingNumbers.changeOutgoingNumber(
        user: anyNamed('user'),
        number: anyNamed('number'),
      ),
    ).thenAnswer((_) async => false);

    expect(await notifier().changeOutgoingNumber(number: other), isFalse);

    expect(state(), isA<Failed>());
  });

  test('keeps do not show again after a change', () async {
    when(
      outgoingNumbers.changeOutgoingNumber(
        user: anyNamed('user'),
        number: anyNamed('number'),
      ),
    ).thenAnswer((_) async => true);
    notifier().doNotShowAgain(true);

    await notifier().changeOutgoingNumber(number: other);

    expect(storage.doNotShowOutgoingNumberSelector, isTrue);
    expect(state().doNotShowAgain, isTrue);
  });
}
