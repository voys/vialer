import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/opening_hours_basic/opening_hours.dart';
import 'package:vialer/data/models/user/client.dart';
import 'package:vialer/data/models/voicemail/voicemail_account.dart';
import 'package:vialer/data/models/voipgrid/client_voip_config.dart';

import '../../../test_factory.dart';

Map<String, dynamic> _encode(Client client) =>
    jsonDecode(jsonEncode(client.toJson())) as Map<String, dynamic>;

Client _roundTrip(Client client) => Client.fromJson(_encode(client));

const _voicemail = VoicemailAccount(
  id: '1',
  name: 'Sales',
  description: 'After hours',
  uuid: 'voicemail-uuid',
);

const _openingHoursModule = OpeningHoursModule(id: 'oh', name: 'Office');

void main() {
  group('copyWith', () {
    late Client client;

    setUp(() {
      client =
          TestFactory.client(
            outgoingNumbers: [TestFactory.outgoingNumber()],
            enabledModules: [Module.callRecording],
          ).copyWith(
            voicemailAccounts: () => [_voicemail],
            openingHoursModules: () => [_openingHoursModule],
            currentTemporaryRedirect: () => TemporaryRedirect(
              endsAt: DateTime.utc(2026, 12, 24),
              destination: const TemporaryRedirectDestination.voicemail(
                _voicemail,
              ),
            ),
          );
    });

    test('keeps every value when nothing is passed', () {
      expect(client.copyWith(), client);
    });

    test('resets the iterables to empty when their callback returns null', () {
      final copy = client.copyWith(
        outgoingNumbers: () => null,
        voicemailAccounts: () => null,
        openingHoursModules: () => null,
      );

      expect(copy.outgoingNumbers, isEmpty);
      expect(copy.voicemailAccounts, isEmpty);
      expect(copy.openingHoursModules, isEmpty);
    });

    test('clears the temporary redirect when its callback returns null', () {
      expect(
        client
            .copyWith(currentTemporaryRedirect: () => null)
            .currentTemporaryRedirect,
        isNull,
      );
    });

    test('replaces the outgoing numbers', () {
      final numbers = [TestFactory.outgoingNumber()];

      expect(client.copyWith(outgoingNumbers: () => numbers).outgoingNumbers, [
        ...numbers,
      ]);
    });

    test('replaces simple values', () {
      final voip = TestFactory.clientVoipConfig();
      final copy = client.copyWith(
        id: 7,
        uuid: 'uuid',
        name: 'Voys',
        url: Uri.parse('https://example.com'),
        voip: voip,
        enabledModules: [],
      );

      expect(copy.id, 7);
      expect(copy.uuid, 'uuid');
      expect(copy.name, 'Voys');
      expect(copy.url, Uri.parse('https://example.com'));
      expect(copy.voip, voip);
      expect(copy.enabledModules, isEmpty);
    });
  });

  group('JSON', () {
    test('round trips every field', () {
      final redirect = TemporaryRedirect(
        id: 'redirect',
        endsAt: DateTime.utc(2026, 12, 24, 17),
        destination: const TemporaryRedirectDestination.voicemail(_voicemail),
      );
      final client =
          TestFactory.client(
            outgoingNumbers: [
              TestFactory.outgoingNumber(description: 'Sales'),
              const OutgoingNumber.suppressed(),
            ],
            enabledModules: Module.values,
          ).copyWith(
            voicemailAccounts: () => [_voicemail],
            openingHoursModules: () => [_openingHoursModule],
            currentTemporaryRedirect: () => redirect,
          );

      final roundTripped = _roundTrip(client);

      expect(roundTripped.id, client.id);
      expect(roundTripped.uuid, client.uuid);
      expect(roundTripped.name, client.name);
      expect(roundTripped.url, client.url);
      expect(roundTripped.voip, client.voip);
      expect(
        roundTripped.outgoingNumbers.toList(),
        client.outgoingNumbers.toList(),
      );
      expect(
        roundTripped.outgoingNumbers.first.descriptionOrEmpty,
        'Sales',
      );
      expect(roundTripped.voicemailAccounts.toList(), [_voicemail]);
      expect(roundTripped.openingHoursModules.toList(), [_openingHoursModule]);
      expect(roundTripped.currentTemporaryRedirect, redirect);
      expect(roundTripped.enabledModules, Module.values);
    });

    test('stores opening hours modules under the openingHours key', () {
      final client = TestFactory.client().copyWith(
        openingHoursModules: () => [_openingHoursModule],
      );

      expect(_encode(client), contains('openingHours'));
      expect(_encode(client), isNot(contains('openingHoursModules')));
    });

    test('defaults missing iterables to empty', () {
      final json = _encode(TestFactory.client())
        ..remove('outgoingNumbers')
        ..remove('voicemailAccounts')
        ..remove('openingHours')
        ..remove('enabledModules');

      final client = Client.fromJson(json);

      expect(client.outgoingNumbers, isEmpty);
      expect(client.voicemailAccounts, isEmpty);
      expect(client.openingHoursModules, isEmpty);
      expect(client.enabledModules, isEmpty);
      expect(client.currentTemporaryRedirect, isNull);
    });

    test('falls back to the brand voip config when it is missing', () {
      final json = _encode(TestFactory.client())..remove('voip');

      final client = Client.fromJson(json);

      expect(client.voip, ClientVoipConfig.fallback());
      expect(client.voip.isFallback, isTrue);
    });

    test('reads legacy outgoing numbers stored as plain strings', () {
      final json = _encode(TestFactory.client())
        ..['outgoingNumbers'] = [TestFactory.mobileNumber, 'suppressed'];

      final numbers = Client.fromJson(json).outgoingNumbers.toList();

      expect(numbers, [
        const OutgoingNumber.unsuppressed(TestFactory.mobileNumber),
        const OutgoingNumber.suppressed(),
      ]);
    });

    test('reads a voicemail account with a numeric id', () {
      final json = _encode(TestFactory.client())
        ..['voicemailAccounts'] = [
          {'id': 12, 'name': 'Sales', 'description': null},
        ];

      expect(
        Client.fromJson(json).voicemailAccounts.single,
        const VoicemailAccount(id: '12', name: 'Sales', description: null),
      );
    });

    test('decoded iterables can be iterated more than once', () {
      final client = _roundTrip(
        TestFactory.client(outgoingNumbers: [TestFactory.outgoingNumber()]),
      );

      expect(client.outgoingNumbers.toList(), client.outgoingNumbers.toList());
    });

    test('a client is == to its decoded copy', () {
      final client = TestFactory.client(
        outgoingNumbers: [TestFactory.outgoingNumber()],
      );
      final decoded = _roundTrip(client);

      expect(client == decoded, isTrue);
      expect(decoded.hashCode, client.hashCode);
    });

    test('two decoded copies are == to each other', () {
      final json = _encode(
        TestFactory.client(outgoingNumbers: [TestFactory.outgoingNumber()]),
      );

      expect(Client.fromJson(json) == Client.fromJson(json), isTrue);
    });
  });
}
