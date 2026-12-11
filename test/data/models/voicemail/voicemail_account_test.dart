import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/voicemail/voicemail_account.dart';

void main() {
  test('reads a string id', () {
    final account = VoicemailAccount.fromJson({
      'id': '12',
      'name': 'Sales',
      'description': 'After hours',
      'uuid': 'uuid',
    });

    expect(
      account,
      const VoicemailAccount(
        id: '12',
        name: 'Sales',
        description: 'After hours',
        uuid: 'uuid',
      ),
    );
  });

  test('reads a numeric id as a string', () {
    expect(
      VoicemailAccount.fromJson({
        'id': 12,
        'name': 'Sales',
        'description': null,
      }).id,
      '12',
    );
  });

  test('defaults a missing uuid to empty for accounts stored before it', () {
    expect(
      VoicemailAccount.fromJson({
        'id': '12',
        'name': 'Sales',
        'description': null,
      }).uuid,
      isEmpty,
    );
  });

  test('round trips through JSON', () {
    const account = VoicemailAccount(
      id: '12',
      name: 'Sales',
      description: null,
      uuid: 'uuid',
    );

    expect(VoicemailAccount.fromJson(account.toJson()), account);
  });
}
