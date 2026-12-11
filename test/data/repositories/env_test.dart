import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/feature/feature.dart';
import 'package:vialer/data/repositories/env.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<EnvRepository> createEnv(String contents) async {
    rootBundle.evict('.env');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(message!.buffer.asUint8List());
          if (key != '.env') return null;
          return ByteData.sublistView(utf8.encode(contents));
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', null),
    );

    return EnvRepository.create();
  }

  test('exposes the configured values', () async {
    final env = await createEnv('''
SENTRY_DSN=https://key@sentry.example.com/1
LOGENTRIES_ANDROID_TOKEN=android-log
LOGENTRIES_IOS_TOKEN=ios-log
SEGMENT_ANDROID_KEY=android-segment
SEGMENT_IOS_KEY=ios-segment
MERGE_REQUEST=123
BRANCH=feature
TAG=v7.1.0
DEV_USERNAME=dev@example.com
DEV_PASSWORD=dev-password
''');

    expect(env.errorTrackingDsn, 'https://key@sentry.example.com/1');
    expect(env.logentriesAndroidToken, 'android-log');
    expect(env.logentriesIosToken, 'ios-log');
    expect(env.segmentAndroidKey, 'android-segment');
    expect(env.segmentIosKey, 'ios-segment');
    expect(env.mergeRequest, '123');
    expect(env.branch, 'feature');
    expect(env.tag, 'v7.1.0');
    expect(env.devUsername, 'dev@example.com');
    expect(env.devPassword, 'dev-password');
  });

  test('missing values are empty', () async {
    final env = await createEnv('OTHER=value');

    expect(env.errorTrackingDsn, isEmpty);
    expect(env.get('UNKNOWN'), isEmpty);
    expect(env.isProduction, isFalse);
    expect(env.iosSandboxPushNotifications, isFalse);
  });

  group('booleans', () {
    for (final value in ['1', 'true', 'TRUE', 'True']) {
      test('"$value" is true', () async {
        final env = await createEnv('''
IS_PRODUCTION=$value
ENABLE_IOS_SANDBOX_PUSH_NOTIFICATIONS=$value
''');

        expect(env.isProduction, isTrue);
        expect(env.iosSandboxPushNotifications, isTrue);
      });
    }

    for (final value in ['0', 'false', 'yes', '']) {
      test('"$value" is false', () async {
        final env = await createEnv('IS_PRODUCTION=$value\nOTHER=1');

        expect(env.isProduction, isFalse);
      });
    }
  });

  test('feature flags use the constant cased feature name', () async {
    final env = await createEnv('FEATURE_PLACEHOLDER=true');

    expect(env.isFeatureFlagEnabled(Feature.placeholder), isTrue);
  });

  test('feature flags are disabled when not configured', () async {
    final env = await createEnv('OTHER=1');

    expect(env.isFeatureFlagEnabled(Feature.placeholder), isFalse);
  });

  test('is not running integration tests', () async {
    final env = await createEnv('OTHER=1');

    expect(env.inTest, isFalse);
  });
}
