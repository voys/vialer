import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/voipgrid/client_voip_config.dart';
import 'package:vialer/data/repositories/calling/voip/client_voip_config_repository.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../../chopper_responses.dart';

void main() {
  late MockVoipgridService service;
  late MockStorageRepository storage;

  setUp(() {
    provideDummyResponses();
    service = MockVoipgridService();
    storage = MockStorageRepository();
    registerMock<StorageRepository>(storage);
  });

  void onboard() {
    when(storage.user).thenReturn(TestFactory.user());
    when(storage.hasCompletedOnboarding).thenReturn(true);
  }

  test('returns the fallback without a request when not onboarded', () async {
    final config = await ClientVoipConfigRepository(service).get();

    expect(config, ClientVoipConfig.fallback());
    verifyNever(service.getMiddleware());
  });

  test('returns the fallback when logged in but not onboarded', () async {
    when(storage.user).thenReturn(TestFactory.user());

    final config = await ClientVoipConfigRepository(service).get();

    expect(config.isFallback, isTrue);
    verifyNever(service.getMiddleware());
  });

  test('returns the config from the api when onboarded', () async {
    onboard();
    when(service.getMiddleware()).thenAnswer(
      (_) async => successResponse({
        'MIDDLEWARE': 'middleware.example.com',
        'SIP_TLS': 'sip.example.com',
      }),
    );

    final config = await ClientVoipConfigRepository(service).get();

    expect(
      config,
      ClientVoipConfig(
        middlewareUrl: Uri.parse('https://middleware.example.com'),
        sipUrl: Uri.parse('sip.example.com'),
      ),
    );
  });

  test('keeps a middleware url that already has a scheme', () async {
    onboard();
    when(service.getMiddleware()).thenAnswer(
      (_) async => successResponse({
        'MIDDLEWARE': 'https://middleware.example.com',
        'SIP_TLS': 'sip.example.com',
      }),
    );

    final config = await ClientVoipConfigRepository(service).get();

    expect(config.middlewareUrl, Uri.parse('https://middleware.example.com'));
  });

  test('returns the fallback when the request fails', () async {
    onboard();
    when(service.getMiddleware()).thenAnswer((_) async => errorResponse(500));

    final config = await ClientVoipConfigRepository(service).get();

    expect(config.isFallback, isTrue);
  });
}
