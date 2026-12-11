import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/user/refresh/tasks/voipgrid_user_permissions.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/calling/outgoing_number/outgoing_numbers.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/call/widgets/outgoing_number_prompt/item.dart';
import 'package:vialer/presentation/features/call/widgets/outgoing_number_prompt/show_prompt.dart';
import 'package:vialer/presentation/resources/localizations.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';
import 'package:vialer/presentation/shared/widgets/brand_provider/widget.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';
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

  late StorageRepository storage;
  late FakeCallerCubit caller;
  late List<OutgoingNumber?> callbacks;

  Future<void> setUpUser({
    List<OutgoingNumber>? numbers,
    Permissions permissions = const {Permission.canChangeOutgoingNumber},
  }) async {
    storage = await registerInMemoryStorage(
      user: TestFactory.user(
        client: TestFactory.client(outgoingNumbers: numbers ?? [office, sales]),
        permissions: permissions,
      ),
    );
    await dependencyLocator<SettingsRepository>().change(
      CallSetting.outgoingNumber,
      office,
    );
  }

  setUp(() {
    callbacks = [];
    final outgoingNumbers = MockOutgoingNumbersRepository();
    registerMock<OutgoingNumbersRepository>(outgoingNumbers);
    registerMock<MetricsRepository>(MockMetricsRepository());
    registerMock<AuthRepository>(MockAuthRepository());
    registerEventBus();
    caller = FakeCallerCubit(const CanCall());

    when(
      outgoingNumbers.changeOutgoingNumber(
        user: anyNamed('user'),
        number: anyNamed('number'),
      ),
    ).thenAnswer((_) async => true);
  });

  tearDown(() async => caller.close());

  /// The prompt is a dialog on the root navigator, so the caller has to be
  /// provided above the app, like it is in the real app.
  Future<void> prompt(WidgetTester tester, String destination) async {
    await tester.pumpWidget(
      ProviderScope(
        child: BlocProvider<CallerCubit>.value(
          value: caller,
          child: BrandProvider(
            brand: TestFactory.brand(),
            child: Builder(
              builder: (context) => MaterialApp(
                theme: context.brand.theme.themeData,
                localizationsDelegates: const [
                  VialerLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                supportedLocales: VialerLocalizations.locales.map(Locale.new),
                home: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showOutgoingNumberPrompt(
                      context,
                      destination,
                      callbacks.add,
                    ),
                    child: const Text('Call'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Call'));
    await tester.pumpAndSettle();
  }

  final dialog = find.byType(SimpleDialog);

  group('calls straight away without asking', () {
    testWidgets('for an internal number', (tester) async {
      await setUpUser();

      await prompt(tester, '245');

      expect(dialog, findsNothing);
      expect(callbacks, [null]);
    });

    testWidgets('without permission to change the number', (tester) async {
      await setUpUser(permissions: const {});

      await prompt(tester, TestFactory.mobileNumber);

      expect(dialog, findsNothing);
      expect(callbacks, [null]);
    });

    testWidgets('with only one outgoing number', (tester) async {
      await setUpUser(numbers: [office]);

      await prompt(tester, TestFactory.mobileNumber);

      expect(dialog, findsNothing);
      expect(callbacks, [null]);
    });

    testWidgets('when asked not to ask again', (tester) async {
      await setUpUser();
      storage.doNotShowOutgoingNumberSelector = true;

      await prompt(tester, TestFactory.mobileNumber);

      expect(dialog, findsNothing);
      expect(callbacks, [null]);
    });
  });

  group('for an external number', () {
    setUp(() async => setUpUser());

    testWidgets('asks which number to use', (tester) async {
      await prompt(tester, TestFactory.mobileNumber);

      expect(dialog, findsOneWidget);
      expect(callbacks, isEmpty);
    });

    testWidgets('asks for a number dialled with a leading 0', (tester) async {
      await prompt(tester, '0201234567');

      expect(dialog, findsOneWidget);
    });

    testWidgets('closes and calls back with the chosen number', (
      tester,
    ) async {
      await prompt(tester, TestFactory.mobileNumber);

      await tester.tap(
        find.descendant(
          of: find.ancestor(
            of: find.text('Sales'),
            matching: find.byType(OutgoingNumberItem),
          ),
          matching: find.byType(IconButton),
        ),
      );
      await tester.pumpAndSettle();

      expect(dialog, findsNothing);
      expect(callbacks, [sales]);
    });

    testWidgets('does not call back when dismissed', (tester) async {
      await prompt(tester, TestFactory.mobileNumber);

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(dialog, findsNothing);
      expect(callbacks, isEmpty);
    });
  });
}
