import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/relations/user_availability_status.dart';

void main() {
  test('round trips every status by name', () {
    for (final status in UserAvailabilityStatus.values) {
      final json = UserAvailabilityStatus.serializeToJson(status);

      expect(json, status.name);
      expect(UserAvailabilityStatus.fromJson(json), status);
    }
  });

  test('throws for an unknown name', () {
    expect(
      () => UserAvailabilityStatus.fromJson('away'),
      throwsArgumentError,
    );
  });
}
