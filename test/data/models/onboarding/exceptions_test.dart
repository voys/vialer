import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/onboarding/exceptions.dart';

void main() {
  test('FailedToRetrieveUserException describes the error and code', () {
    expect(
      FailedToRetrieveUserException(
        statusCode: 401,
        error: 'Unauthorized',
      ).toString(),
      'FailedToRetrieveUserException: Unauthorized with error code: 401',
    );
  });
}
