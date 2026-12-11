import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/voipgrid/user_permissions.dart';
import 'package:vialer/domain/usecases/calling/outgoing_number/should_prompt_user_for_outgoing_number.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late StorageRepository storage;

  Future<void> setUpUser({
    bool canChangeOutgoingNumber = true,
    int outgoingNumbers = 2,
  }) async {
    storage = await registerInMemoryStorage(
      user: TestFactory.user(
        permissions: {
          if (canChangeOutgoingNumber) Permission.canChangeOutgoingNumber,
        },
        client: TestFactory.client(
          outgoingNumbers: [
            for (var i = 0; i < outgoingNumbers; i++)
              TestFactory.outgoingNumber(),
          ],
        ),
      ),
    );
  }

  bool shouldPrompt(String destination) =>
      ShouldPromptUserForOutgoingNumber()(destination: destination);

  test('prompts for an external number', () async {
    await setUpUser();

    expect(shouldPrompt(TestFactory.mobileNumber), isTrue);
    expect(shouldPrompt('0612345678'), isTrue);
  });

  test('does not prompt for an internal number', () async {
    await setUpUser();

    expect(shouldPrompt('201'), isFalse);
  });

  test('does not prompt without permission to change it', () async {
    await setUpUser(canChangeOutgoingNumber: false);

    expect(shouldPrompt(TestFactory.mobileNumber), isFalse);
  });

  test('does not prompt with a single outgoing number', () async {
    await setUpUser(outgoingNumbers: 1);

    expect(shouldPrompt(TestFactory.mobileNumber), isFalse);
  });

  test('does not prompt without outgoing numbers', () async {
    await setUpUser(outgoingNumbers: 0);

    expect(shouldPrompt(TestFactory.mobileNumber), isFalse);
  });

  test('does not prompt when asked not to anymore', () async {
    await setUpUser();
    storage.doNotShowOutgoingNumberSelector = true;

    expect(shouldPrompt(TestFactory.mobileNumber), isFalse);
  });

  test('prompts again once allowed again', () async {
    await setUpUser();
    storage
      ..doNotShowOutgoingNumberSelector = true
      ..doNotShowOutgoingNumberSelector = false;

    expect(shouldPrompt(TestFactory.mobileNumber), isTrue);
  });
}
