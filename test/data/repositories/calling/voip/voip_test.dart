import 'package:flutter/services.dart';
import 'package:flutter_phone_lib/flutter_phone_lib.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/voip/unable_to_initialize_phone_lib.dart';
import 'package:vialer/data/models/user/info/build_info.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/models/voipgrid/client_voip_config.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/voip/prepare_voip_preferences.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> calls;
  late Map<String, int> failuresLeft;
  late VoipRepository repository;

  final user = TestFactory.user(
    appAccount: TestFactory.appAccount(sipUserId: '123456789', password: 'pw'),
  );
  final clientConfig = TestFactory.clientVoipConfig(
    sipUrl: Uri.parse('sip.example.com'),
  );
  final brand = TestFactory.brand(appName: 'Vialer');
  const buildInfo = BuildInfo(
    version: '7.1.0',
    packageName: 'com.voipgrid.vialer',
    isProduction: false,
  );

  List<String> methods() => calls.map((c) => c.method).toList();

  Future<void> initializeAndStart({
    User? forUser,
    ClientVoipConfig? config,
  }) => repository.initializeAndStart(
    user: forUser ?? user,
    clientConfig: config ?? clientConfig,
    brand: brand,
    buildInfo: buildInfo,
  );

  setUp(() {
    calls = [];
    failuresLeft = {};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(PhoneLib.channel, (call) async {
          calls.add(call);
          final failures = failuresLeft[call.method] ?? 0;
          if (failures > 0) {
            failuresLeft[call.method] = failures - 1;
            throw PlatformException(code: 'failed');
          }
          return null;
        });

    provideDummy<Preferences>(Preferences.standard);
    final preferences = MockPrepareVoipPreferences();
    registerMock<PrepareVoipPreferences>(preferences);
    when(preferences()).thenAnswer((_) async => Preferences.standard);

    repository = VoipRepository();
  });

  tearDown(() async {
    await repository.close();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(PhoneLib.channel, null);
  });

  group('initializeAndStart', () {
    test('initializes and starts the phone lib', () async {
      await initializeAndStart();

      expect(methods(), [
        'initializePhoneLib',
        'PhoneLib.start',
        'EventsManager.listen',
      ]);
      expect(await repository.hasStarted, isTrue);
    });

    test('authenticates over TLS when encryption is used', () async {
      await initializeAndStart();

      final arguments = calls.first.arguments as List<Object?>;
      expect(arguments[1], {
        'username': '123456789',
        'password': 'pw',
        'domain': 'sip.example.com',
        'port': 5061,
        'secure': true,
      });
    });

    test('authenticates without TLS when encryption is not used', () async {
      await initializeAndStart(
        forUser: user.copyWith(
          appAccount: () => TestFactory.appAccount(useEncryption: false),
        ),
      );

      final auth = (calls.first.arguments as List<Object?>)[1] as Map;
      expect(auth['port'], 5060);
      expect(auth['secure'], isFalse);
    });

    test('passes the preferences and a user agent with the version', () async {
      await initializeAndStart();

      final arguments = calls.first.arguments as List<Object?>;
      expect(arguments[0], Preferences.standard.toJson());
      expect(arguments[2], matches(RegExp(r'^Vialer (iOS|Android) v7\.1\.0$')));
    });

    test('does nothing when already started', () async {
      await initializeAndStart();
      calls.clear();

      await initializeAndStart();

      expect(calls, isEmpty);
    });

    test('retries initializing once', () async {
      failuresLeft['initializePhoneLib'] = 1;

      await initializeAndStart();

      expect(
        methods().where((m) => m == 'initializePhoneLib'),
        hasLength(2),
      );
      expect(await repository.hasStarted, isTrue);
    });

    test('retries starting once', () async {
      failuresLeft['PhoneLib.start'] = 1;

      await initializeAndStart();

      expect(methods().where((m) => m == 'PhoneLib.start'), hasLength(2));
      expect(await repository.hasStarted, isTrue);
    });

    test('has not started when starting keeps failing', () async {
      failuresLeft['PhoneLib.start'] = 2;

      await initializeAndStart();

      expect(await repository.hasStarted, isFalse);
    });
  });

  group('after starting', () {
    setUp(() async {
      await initializeAndStart();
      calls.clear();
    });

    test('calls the number without whitespace', () async {
      await repository.call(' 06 1234\t5678 ');

      expect(calls.single.method, 'PhoneLib.call');
      expect(calls.single.arguments, '0612345678');
    });

    test('stop stops the phone lib', () async {
      await repository.stop();

      expect(methods(), ['PhoneLib.stop']);
    });

    test('refreshes the preferences', () async {
      await repository.refreshPreferences(user);

      expect(methods(), ['PhoneLib.updatePreferences']);
    });

    test('close unregisters before stopping', () async {
      await repository.close();

      expect(
        methods(),
        containsAllInOrder(['PhoneLib.unregister', 'PhoneLib.stop']),
      );
    });

    test('close still closes when unregistering fails', () async {
      failuresLeft['PhoneLib.unregister'] = 1;

      await repository.close();

      expect(methods(), contains('PhoneLib.stop'));
    });

    test('is initialized again with the same values after closing', () async {
      await repository.close();
      calls.clear();

      await repository.call(TestFactory.mobileNumber);

      expect(methods(), [
        'initializePhoneLib',
        'PhoneLib.start',
        'EventsManager.listen',
        'PhoneLib.call',
      ]);
    });
  });

  group('before starting', () {
    test('using the phone lib throws', () {
      expect(
        repository.call(TestFactory.mobileNumber),
        throwsA(isA<UnableToInitializePhoneLibException>()),
      );
    });

    test('stop does nothing', () async {
      await repository.stop();

      expect(calls, isEmpty);
    });

    test('refreshing preferences does nothing', () async {
      await repository.refreshPreferences(user);

      expect(calls, isEmpty);
    });

    test('close does nothing', () async {
      await repository.close();

      expect(calls, isEmpty);
    });
  });
}
