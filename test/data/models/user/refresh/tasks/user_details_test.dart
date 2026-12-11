import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/models/user/client.dart';
import 'package:vialer/data/models/user/refresh/tasks/user_details.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/calling/voip/destination_repository.dart';
import 'package:vialer/data/repositories/user/details/user_details.dart';

import '../../../../../mocks.dart';
import '../../../../../test_factory.dart';
import '../../../../../utils/dependency_locator.dart';

void main() {
  late MockUserDetailsRepository repository;
  late MockDestinationRepository destinations;
  late User user;

  setUp(() async {
    repository = MockUserDetailsRepository();
    registerMock<UserDetailsRepository>(repository);
    destinations = MockDestinationRepository();
    registerMock<DestinationRepository>(destinations);
    user = TestFactory.user(webphoneAccountId: '999');
    await registerInMemoryStorage(user: user);
  });

  void respondWith(Map<String, dynamic> json) => when(
    repository.getUserDetails(),
  ).thenAnswer((_) async => UserDetails.fromJson(json));

  test('changes nothing when the details cannot be fetched', () async {
    final mutator = await const RefreshUserDetails()(user);

    expect(mutator(user), same(user));
    verifyZeroInteractions(destinations);
    expect(user.settings.has(CallSetting.destination), isFalse);
  });

  group('with details', () {
    setUp(
      () => respondWith(
        _userDetailsJson(
          selectedDestination: {
            'id': '55',
            'uuid': 'selected',
            'voip_account': _voipAccountJson(id: '1'),
          },
          app: {'use_mobile_number_as_fallback': true},
          webphone: {'voip_account': _voipAccountJson(id: '77')},
          client: {
            'modules': {
              'callrecording': true,
              'intelligence': {
                'transcribe_callrecordings': true,
                'summarize_call_transcriptions': false,
              },
            },
          },
        ),
      ),
    );

    test('stores the id needed to change the destination', () async {
      await const RefreshUserDetails()(user);

      verify(destinations.selectedUserDestinationId = 55);
    });

    test('sets the webphone account and enabled modules', () async {
      final mutator = await const RefreshUserDetails()(user);
      final result = mutator(user);

      expect(result.webphoneAccountId, '77');
      expect(result.client.enabledModules, [
        Module.callRecording,
        Module.transcribeCallRecordings,
      ]);
    });

    test('stores destinations and settings when applied', () async {
      final mutator = await const RefreshUserDetails()(user);

      // Side effects belong to the mutator so they only happen when the
      // refresh is applied.
      verifyNever(destinations.updateDestinations(any));

      mutator(user);

      final available =
          verify(destinations.updateDestinations(captureAny)).captured.single
              as Iterable<Destination>;
      expect(available.map((d) => d.identifier), [2, 1]);
      expect(user.settings.get(CallSetting.destination), 1);
      expect(user.settings.get(CallSetting.useMobileNumberAsFallback), true);
    });
  });

  test('falls back when optional details are missing', () async {
    respondWith(_userDetailsJson());

    final mutator = await const RefreshUserDetails()(user);
    final result = mutator(user);

    expect(result.webphoneAccountId, isNull);
    expect(result.client.enabledModules, isEmpty);
    expect(
      user.settings.get(CallSetting.destination),
      const Destination.notAvailable().identifier,
    );
    expect(user.settings.get(CallSetting.useMobileNumberAsFallback), false);
    verifyNever(destinations.selectedUserDestinationId = any);
  });

  test('uses a selected fixed destination', () async {
    respondWith(
      _userDetailsJson(
        selectedDestination: {
          'id': '55',
          'uuid': 'selected',
          'fixed_destination': _fixedDestinationJson(id: '2'),
        },
      ),
    );

    final mutator = await const RefreshUserDetails()(user);
    mutator(user);

    expect(user.settings.get(CallSetting.destination), 2);
  });

  test('enables no modules when the client has none enabled', () async {
    respondWith(_userDetailsJson(client: {'modules': <String, dynamic>{}}));

    final mutator = await const RefreshUserDetails()(user);

    expect(mutator(user).client.enabledModules, isEmpty);
  });
}

Map<String, dynamic> _voipAccountJson({required String id}) => {
  'id': id,
  'uuid': 'voip-account-$id',
  'account_id': '10$id',
  'description': 'Desk phone',
  'internal_number': '201',
  'status': 'available',
};

Map<String, dynamic> _fixedDestinationJson({required String id}) => {
  'id': id,
  'uuid': 'fixed-$id',
  'phone_number': TestFactory.mobileNumber,
  'description': 'Mobile',
};

Map<String, dynamic> _userDetailsJson({
  Map<String, dynamic>? selectedDestination,
  Map<String, dynamic>? app,
  Map<String, dynamic>? webphone,
  Map<String, dynamic>? client,
}) => {
  'first_name': 'Jane',
  'last_name': 'Doe',
  'internal_number': '201',
  'destinations': {
    'voip_accounts': [_voipAccountJson(id: '1')],
    'fixed_destinations': [_fixedDestinationJson(id: '2')],
  },
  'selected_destination': ?selectedDestination,
  'app': ?app,
  'webphone': ?webphone,
  'client': ?client,
};
