import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/domain/usecases/calling/get_latest_dialed_number.dart';

import '../../../test_factory.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('returns null when nothing was dialed yet', () async {
    await registerInMemoryStorage();

    expect(GetLatestDialedNumberUseCase()(), isNull);
  });

  test('returns the last dialed number', () async {
    final storage = await registerInMemoryStorage();
    storage.lastDialedNumber = TestFactory.mobileNumber;

    expect(GetLatestDialedNumberUseCase()(), TestFactory.mobileNumber);
  });
}
