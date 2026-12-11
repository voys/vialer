import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/calling/outgoing_number/outgoing_numbers.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/call/widgets/outgoing_number_prompt/item.dart';
import 'package:vialer/presentation/features/call/widgets/outgoing_number_prompt/widget.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';
import '../../../../../utils/widget_test_wrapper.dart';
import '../../fakes.dart';

void main() {
  final office = TestFactory.outgoingNumber(
    number: '+31201111111',
    description: 'Office',
  );
  final sales = TestFactory.outgoingNumber(
    number: '+31202222222',
    description: 'Sales',
  );
  final support = TestFactory.outgoingNumber(
    number: '+31203333333',
    description: 'Support',
  );
  final finance = TestFactory.outgoingNumber(
    number: '+31204444444',
    description: 'Finance',
  );

  late StorageRepository storage;
  late MockOutgoingNumbersRepository outgoingNumbers;
  late MockMetricsRepository metrics;
  late FakeCallerCubit caller;
  late List<OutgoingNumber> configured;

  Future<void> setUpUser({
    required List<OutgoingNumber> numbers,
    required OutgoingNumber current,
  }) async {
    storage = await registerInMemoryStorage(
      user: TestFactory.user(
        client: TestFactory.client(outgoingNumbers: numbers),
      ),
    );
    await dependencyLocator<SettingsRepository>().change(
      CallSetting.outgoingNumber,
      current,
    );
  }

  setUp(() {
    configured = [];
    outgoingNumbers = MockOutgoingNumbersRepository();
    registerMock<OutgoingNumbersRepository>(outgoingNumbers);
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    registerMock<AuthRepository>(MockAuthRepository());
    registerEventBus();
    caller = FakeCallerCubit(const CanCall());

    when(
      outgoingNumbers.changeOutgoingNumber(
        user: anyNamed('user'),
        number: anyNamed('number'),
      ),
    ).thenAnswer((_) async => true);
    when(
      outgoingNumbers.suppressOutgoingNumber(user: anyNamed('user')),
    ).thenAnswer((_) async => true);
  });

  tearDown(() async => caller.close());

  Future<void> pumpPrompt(WidgetTester tester) => tester.pumpLocalizedWidget(
    BlocProvider<CallerCubit>.value(
      value: caller,
      child: SingleChildScrollView(
        child: OutgoingNumberPrompt(onOutgoingNumberConfigured: configured.add),
      ),
    ),
  );

  Finder itemOf(String text) => find.ancestor(
    of: find.text(text),
    matching: find.byType(OutgoingNumberItem),
  );

  Future<void> choose(WidgetTester tester, String text) async {
    await tester.tap(
      find.descendant(of: itemOf(text), matching: find.byType(IconButton)),
    );
    await tester.pumpAndSettle();
  }

  group('with a few numbers', () {
    setUp(
      () async => setUpUser(numbers: [office, sales, support], current: office),
    );

    testWidgets('shows the current number, the others and suppression', (
      tester,
    ) async {
      await pumpPrompt(tester);

      expect(
        find.text('Which outgoing number would you like to use?'),
        findsOneWidget,
      );
      expect(find.text('Current'), findsOneWidget);
      expect(itemOf('Office'), findsOneWidget);
      expect(find.text('All numbers'), findsOneWidget);
      expect(itemOf('Sales'), findsOneWidget);
      expect(itemOf('Support'), findsOneWidget);
      expect(find.text('Select a phone number'), findsNothing);
      expect(find.text('Suppress'), findsOneWidget);
      expect(find.text('Anonymous'), findsOneWidget);
      expect(find.text("Don't ask me again"), findsOneWidget);
    });

    testWidgets('changes to a chosen number before calling', (tester) async {
      await pumpPrompt(tester);

      await choose(tester, 'Sales');

      verify(
        outgoingNumbers.changeOutgoingNumber(
          user: anyNamed('user'),
          number: '+31202222222',
        ),
      ).called(1);
      expect(configured, [sales]);
      expect(storage.recentOutgoingNumbers, contains(sales));
    });

    testWidgets('shows progress while the number is changing', (
      tester,
    ) async {
      final change = Completer<bool>();
      when(
        outgoingNumbers.changeOutgoingNumber(
          user: anyNamed('user'),
          number: anyNamed('number'),
        ),
      ).thenAnswer((_) => change.future);
      await pumpPrompt(tester);

      await tester.tap(
        find.descendant(of: itemOf('Sales'), matching: find.byType(IconButton)),
      );
      await tester.pump();

      expect(find.text('Updating outgoing number...'), findsOneWidget);
      expect(configured, isEmpty);

      change.complete(true);
      await tester.pump();

      expect(configured, [sales]);
    });

    testWidgets('shows an error when the number could not be changed', (
      tester,
    ) async {
      when(
        outgoingNumbers.changeOutgoingNumber(
          user: anyNamed('user'),
          number: anyNamed('number'),
        ),
      ).thenAnswer((_) async => false);
      await pumpPrompt(tester);

      await choose(tester, 'Sales');

      expect(find.text('Couldn’t update outgoing number'), findsOneWidget);
      expect(configured, isEmpty);
      verify(
        metrics.track('outgoing-number-prompt-number-changed', {
          'success': false,
          'doNotShowAgain': false,
        }),
      ).called(1);
    });

    testWidgets('keeps the current number without changing anything', (
      tester,
    ) async {
      await pumpPrompt(tester);

      await choose(tester, 'Office');

      verifyNever(
        outgoingNumbers.changeOutgoingNumber(
          user: anyNamed('user'),
          number: anyNamed('number'),
        ),
      );
      verify(metrics.track('outgoing-number-prompt-current-used')).called(1);
      expect(configured, [office]);
    });

    testWidgets('suppresses the number', (tester) async {
      await pumpPrompt(tester);

      await choose(tester, 'Anonymous');

      verify(
        outgoingNumbers.suppressOutgoingNumber(user: anyNamed('user')),
      ).called(1);
      expect(configured, [const OutgoingNumber.suppressed()]);
    });

    testWidgets('remembers not to ask again', (tester) async {
      await pumpPrompt(tester);

      await tester.tap(find.text("Don't ask me again"));
      await tester.pump();

      expect(storage.doNotShowOutgoingNumberSelector, isTrue);
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

      await tester.tap(find.text("Don't ask me again"));
      await tester.pump();

      expect(storage.doNotShowOutgoingNumberSelector, isFalse);
    });
  });

  testWidgets('hides suppression when the number is already suppressed', (
    tester,
  ) async {
    await setUpUser(
      numbers: [office, sales],
      current: const OutgoingNumber.suppressed(),
    );

    await pumpPrompt(tester);

    expect(find.text('Suppress'), findsNothing);
    expect(itemOf('Anonymous'), findsOneWidget);
    expect(itemOf('Office'), findsOneWidget);
    expect(itemOf('Sales'), findsOneWidget);
  });

  testWidgets('uses a searchable dialog from 4 numbers on', (tester) async {
    await setUpUser(
      numbers: [office, sales, support, finance],
      current: office,
    );
    storage.recentOutgoingNumbers = [support];

    await pumpPrompt(tester);

    expect(find.text('Select a phone number'), findsOneWidget);
    expect(find.text('Recently chosen'), findsOneWidget);
    expect(itemOf('Support'), findsOneWidget);
    expect(itemOf('Sales'), findsNothing);
  });

  testWidgets('starts with the box ticked when asked not to show again', (
    tester,
  ) async {
    await setUpUser(numbers: [office, sales], current: office);
    storage.doNotShowOutgoingNumberSelector = true;

    await pumpPrompt(tester);

    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
  });
}
