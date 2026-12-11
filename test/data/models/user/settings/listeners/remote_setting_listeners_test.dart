import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/settings/listeners/refresh_voip_preferences.dart';
import 'package:vialer/data/models/user/settings/listeners/update_dnd_status.dart';
import 'package:vialer/data/models/user/settings/listeners/update_mobile_number.dart';
import 'package:vialer/data/models/user/settings/listeners/update_use_mobile_number_as_fallback.dart';
import 'package:vialer/data/models/user/settings/settings.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/relations/availability/availability_status_repository.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';

void main() {
  final user = TestFactory.user();

  group('UpdateMobileNumberListener', () {
    late MockAuthRepository auth;
    late MockMetricsRepository metrics;

    setUp(() {
      auth = MockAuthRepository();
      metrics = MockMetricsRepository();
      registerMock<AuthRepository>(auth);
      registerMock<MetricsRepository>(metrics);
    });

    test('handles the mobile number setting', () {
      expect(
        UpdateMobileNumberListener().shouldHandle(CallSetting.mobileNumber),
        isTrue,
      );
    });

    test('changes the number remotely and tracks it', () async {
      when(
        auth.changeMobileNumber(TestFactory.mobileNumber),
      ).thenAnswer((_) async => true);

      final result = await UpdateMobileNumberListener()
          .applySettingsSideEffects(user, TestFactory.mobileNumber);

      expect(result.failed, isFalse);
      verify(metrics.track('mobile-number-changed')).called(1);
    });

    test('fails without tracking when the change fails', () async {
      when(auth.changeMobileNumber(any)).thenAnswer((_) async => false);

      final result = await UpdateMobileNumberListener()
          .applySettingsSideEffects(user, TestFactory.mobileNumber);

      expect(result.failed, isTrue);
      verifyNever(metrics.track(any));
    });
  });

  group('UpdateUseMobileNumberAsFallbackListener', () {
    late MockAuthRepository auth;

    setUp(() {
      auth = MockAuthRepository();
      registerMock<AuthRepository>(auth);
    });

    test('passes the new value on', () async {
      when(
        auth.setUseMobileNumberAsFallback(user, enable: true),
      ).thenAnswer((_) async => true);

      final result = await UpdateUseMobileNumberAsFallbackListener()
          .applySettingsSideEffects(user, true);

      expect(result.failed, isFalse);
    });

    test('fails when the change fails', () async {
      when(
        auth.setUseMobileNumberAsFallback(any, enable: anyNamed('enable')),
      ).thenAnswer((_) async => false);

      final result = await UpdateUseMobileNumberAsFallbackListener()
          .applySettingsSideEffects(user, false);

      expect(result.failed, isTrue);
    });
  });

  group('UpdateAvailabilityStatus', () {
    late MockUserAvailabilityStatusRepository repository;

    setUp(() async {
      repository = MockUserAvailabilityStatusRepository();
      registerMock<UserAvailabilityStatusRepository>(repository);
      await registerInMemoryStorage(user: user);
    });

    test('changes the status of the logged in user', () async {
      when(
        repository.changeStatus(any, UserAvailabilityStatus.doNotDisturb),
      ).thenAnswer((_) async => true);

      final result = await UpdateAvailabilityStatus().applySettingsSideEffects(
        user,
        UserAvailabilityStatus.doNotDisturb,
      );

      expect(result.failed, isFalse);
      final changedFor =
          verify(repository.changeStatus(captureAny, any)).captured.single
              as User;
      expect(changedFor.uuid, user.uuid);
    });

    test('fails when the change fails', () async {
      when(repository.changeStatus(any, any)).thenAnswer((_) async => false);

      final result = await UpdateAvailabilityStatus().applySettingsSideEffects(
        user,
        UserAvailabilityStatus.offline,
      );

      expect(result.failed, isTrue);
    });
  });

  group('RefreshVoipPreferences', () {
    late MockVoipRepository voip;

    setUp(() {
      voip = MockVoipRepository();
      registerMock<VoipRepository>(voip);
    });

    test('handles every setting that affects the voip preferences', () {
      final listener = RefreshVoipPreferences();

      for (final key in <SettingKey>[
        CallSetting.usePhoneRingtone,
        AppSetting.showCallsInNativeRecents,
        AppSetting.enableAdvancedVoipLogging,
      ]) {
        expect(listener.shouldHandle(key), isTrue, reason: '$key');
      }
      expect(listener.shouldHandle(CallSetting.useVoip), isFalse);
    });

    test('refreshes the voip preferences', () async {
      final result = await RefreshVoipPreferences().applySettingsSideEffects(
        user,
        true,
      );

      expect(result.failed, isFalse);
      verify(voip.refreshPreferences(user)).called(1);
    });
  });
}
