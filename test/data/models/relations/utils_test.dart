import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/relations/colleagues/colleague.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';
import 'package:vialer/data/models/relations/utils.dart';

void main() {
  test('maps every colleague status to a user status', () {
    const expected = {
      ColleagueAvailabilityStatus.available: UserAvailabilityStatus.online,
      ColleagueAvailabilityStatus.doNotDisturb:
          UserAvailabilityStatus.doNotDisturb,
      ColleagueAvailabilityStatus.busy: UserAvailabilityStatus.online,
      ColleagueAvailabilityStatus.unknown: UserAvailabilityStatus.online,
      ColleagueAvailabilityStatus.offline: UserAvailabilityStatus.offline,
      ColleagueAvailabilityStatus.availableForColleagues:
          UserAvailabilityStatus.availableForColleagues,
    };

    expect(expected.keys, containsAll(ColleagueAvailabilityStatus.values));

    for (final MapEntry(:key, :value) in expected.entries) {
      expect(key.toUserAvailabilityStatus(), value, reason: '$key');
    }
  });
}
