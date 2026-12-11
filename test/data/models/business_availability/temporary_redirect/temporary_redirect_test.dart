import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/business_availability/temporary_redirect/temporary_redirect.dart';
import 'package:vialer/data/models/voicemail/voicemail_account.dart';

void main() {
  group('displayName', () {
    test('is the voicemail name and description', () {
      const destination = TemporaryRedirectDestination.voicemail(
        VoicemailAccount(id: '1', name: 'Sales', description: 'After hours'),
      );

      expect(destination.displayName, 'Sales - After hours');
    });

    test('is only the voicemail name without a description', () {
      for (final description in [null, '', ' ']) {
        final destination = TemporaryRedirectDestination.voicemail(
          VoicemailAccount(id: '1', name: 'Sales', description: description),
        );

        expect(destination.displayName, 'Sales', reason: '"$description"');
      }
    });

    test('is empty for an unknown destination', () {
      expect(const TemporaryRedirectDestination.unknown().displayName, isEmpty);
    });
  });

  test('round trips both kinds of destination through JSON', () {
    for (final destination in const [
      TemporaryRedirectDestination.voicemail(
        VoicemailAccount(id: '1', name: 'Sales', description: null),
      ),
      TemporaryRedirectDestination.unknown(),
    ]) {
      final redirect = TemporaryRedirect(
        id: 'redirect',
        endsAt: DateTime.utc(2026, 12, 24, 17),
        destination: destination,
      );

      expect(
        TemporaryRedirect.fromJson(
          jsonDecode(jsonEncode(redirect)) as Map<String, dynamic>,
        ),
        redirect,
      );
    }
  });
}
