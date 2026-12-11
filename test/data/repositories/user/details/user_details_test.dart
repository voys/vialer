import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/voip/destination.dart';
import 'package:vialer/data/repositories/user/details/user_details.dart';

import '../../../../mocks.dart';
import '../../chopper_responses.dart';

void main() {
  late MockVoipgridService service;
  late UserDetailsRepository repository;

  const appVoipAccount = {
    'id': '101',
    'uuid': 'app-uuid',
    'account_id': '123456789',
    'description': 'Mobile app',
    'internal_number': '201',
    'status': 'active',
  };

  const deskPhone = {
    'id': '102',
    'uuid': 'desk-uuid',
    'account_id': '123456790',
    'description': 'Desk phone',
    'internal_number': '202',
    'status': 'active',
  };

  const fixedDestination = {
    'id': '301',
    'uuid': 'fixed-uuid',
    'phone_number': '+31201234567',
    'description': 'Office line',
  };

  Map<String, dynamic> detailsJson({
    Map<String, dynamic>? selectedDestination,
    Map<String, dynamic>? app,
  }) => {
    'first_name': 'Jane',
    'last_name': 'Dijk',
    'preposition': 'van',
    'internal_number': '201',
    'destinations': {
      'voip_accounts': [appVoipAccount, deskPhone],
      'fixed_destinations': [fixedDestination],
    },
    'selected_destination': selectedDestination,
    'app': app,
  };

  setUp(() {
    provideDummyResponses();
    service = MockVoipgridService();
    repository = UserDetailsRepository(service);
  });

  void stubDetails(Map<String, dynamic> json) => when(
    service.getUserDetails(),
  ).thenAnswer((_) async => successResponse(json));

  test('maps the basic details', () async {
    stubDetails(detailsJson());

    final details = (await repository.getUserDetails())!;

    expect(details.firstName, 'Jane');
    expect(details.preposition, 'van');
    expect(details.lastName, 'Dijk');
    expect(details.internalNumber, '201');
  });

  test('lists fixed destinations before voip accounts', () async {
    stubDetails(detailsJson());

    final details = (await repository.getUserDetails())!;

    expect(details.availableDestinations, [
      const Destination.phoneNumber(301, 'Office line', '+31201234567'),
      const Destination.phoneAccount(101, 'Mobile app', 123456789, 201),
      const Destination.phoneAccount(102, 'Desk phone', 123456790, 202),
    ]);
  });

  test('has no destinations when none are configured', () async {
    stubDetails({
      ...detailsJson(),
      'destinations': <String, dynamic>{},
    });

    final details = (await repository.getUserDetails())!;

    expect(details.availableDestinations, isEmpty);
  });

  test('maps a selected voip account', () async {
    stubDetails(
      detailsJson(
        selectedDestination: {
          'id': 'selected-id',
          'uuid': 'selected-uuid',
          'voip_account': deskPhone,
        },
      ),
    );

    final details = (await repository.getUserDetails())!;

    expect(
      details.selectedDestination!.asDestination(),
      const Destination.phoneAccount(102, 'Desk phone', 123456790, 202),
    );
  });

  test('maps a selected fixed destination', () async {
    stubDetails(
      detailsJson(
        selectedDestination: {
          'id': 'selected-id',
          'uuid': 'selected-uuid',
          'fixed_destination': fixedDestination,
        },
      ),
    );

    final details = (await repository.getUserDetails())!;

    expect(
      details.selectedDestination!.asDestination(),
      const Destination.phoneNumber(301, 'Office line', '+31201234567'),
    );
  });

  test('has no selected destination when nothing is selected', () async {
    stubDetails(
      detailsJson(
        selectedDestination: {'id': 'selected-id', 'uuid': 'selected-uuid'},
      ),
    );

    final details = (await repository.getUserDetails())!;

    expect(details.selectedDestination!.asDestination(), isNull);
  });

  test('maps the app account', () async {
    stubDetails(
      detailsJson(
        app: {
          'use_mobile_number_as_fallback': true,
          'mobile_number': '+31612345678',
          'voip_account': appVoipAccount,
        },
      ),
    );

    final details = (await repository.getUserDetails())!;

    expect(details.app!.useMobileNumberAsFallback, isTrue);
    expect(details.app!.mobileNumber, '+31612345678');
    expect(
      details.app!.voipAccount!.toDestination(),
      const Destination.phoneAccount(101, 'Mobile app', 123456789, 201),
    );
  });

  test('is null when the request fails', () async {
    when(
      service.getUserDetails(),
    ).thenAnswer((_) async => errorResponse(500));

    expect(await repository.getUserDetails(), isNull);
  });
}
