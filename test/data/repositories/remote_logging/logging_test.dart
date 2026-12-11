import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:vialer/data/repositories/remote_logging/logging.dart';
import 'package:vialer/presentation/util/pigeon.dart';

import '../../../test_factory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const prefix = 'dev.flutter.pigeon.vialer.NativeLogging';
  const methods = [
    'startNativeRemoteLogging',
    'stopNativeRemoteLogging',
    'startNativeConsoleLogging',
    'stopNativeConsoleLogging',
  ];

  late Map<String, List<Object?>> nativeCalls;

  setUp(() {
    nativeCalls = {};
    for (final method in methods) {
      messenger.setMockMessageHandler('$prefix.$method', (message) async {
        nativeCalls[method] =
            NativeLogging.pigeonChannelCodec.decodeMessage(message) as List? ??
            const [];
        return NativeLogging.pigeonChannelCodec.encodeMessage(<Object?>[]);
      });
    }
  });

  tearDown(() {
    for (final method in methods) {
      messenger.setMockMessageHandler('$prefix.$method', null);
    }
  });

  test('passes logs to the callback without anonymizing them', () async {
    Logger.root.level = Level.ALL;
    final logs = <String>[];

    await LoggingRepository().enableConsoleLogging(onLog: logs.add);
    Logger('Dialer').info('Calling ${TestFactory.mobileNumber}');

    expect(logs.single, contains('INFO'));
    expect(
      logs.single,
      contains('Dialer: Calling ${TestFactory.mobileNumber}'),
    );
  });

  group('native remote logging', () {
    test('starts with the token, user and anonymization rules', () async {
      final repository = LoggingRepository();

      await repository.enableNativeRemoteLogging(
        userIdentifier: 'user-uuid',
        token: 'token',
      );

      final arguments = nativeCalls['startNativeRemoteLogging']!;
      expect(arguments[0], 'token');
      expect(arguments[1], 'user-uuid');
      expect(
        (arguments[2]! as Map).values,
        containsAll(['[REDACTED PHONE NUMBER]', '[REDACTED EMAIL]']),
      );
      expect(repository.isNativelyLoggingToRemote, isTrue);
    });

    test('stops', () async {
      final repository = LoggingRepository();
      await repository.enableNativeRemoteLogging(
        userIdentifier: 'user-uuid',
        token: 'token',
      );

      await repository.disableNativeRemoteLogging();

      expect(nativeCalls, contains('stopNativeRemoteLogging'));
      expect(repository.isNativelyLoggingToRemote, isFalse);
    });

    test('is not logging remotely by default', () {
      final repository = LoggingRepository();

      expect(repository.isNativelyLoggingToRemote, isFalse);
      expect(repository.isLoggingToRemote, isFalse);
    });
  });

  test('starts and stops native console logging', () async {
    final repository = LoggingRepository();

    await repository.enableNativeConsoleLogging();
    await repository.disableNativeConsoleLogging();

    expect(
      nativeCalls.keys,
      containsAll(['startNativeConsoleLogging', 'stopNativeConsoleLogging']),
    );
  });

  test('disabling remote logging when it was never enabled', () async {
    final repository = LoggingRepository();

    await repository.disableRemoteLogging();

    expect(repository.isLoggingToRemote, isFalse);
  });

  test('uses the user uuid as logging identifier', () {
    final user = TestFactory.user(uuid: 'user-uuid');

    expect(user.loggingIdentifier, 'user-uuid');
  });
}
