import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/calling/outgoing_number/outgoing_number.dart';
import 'package:vialer/data/models/user/settings/call_setting.dart';
import 'package:vialer/data/models/user/user.dart';
import 'package:vialer/data/repositories/authentication/authentication_repository.dart';
import 'package:vialer/domain/usecases/user/settings/force_update_setting.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late User user;

  setUp(() async {
    user = TestFactory.user();
    await registerInMemoryStorage(user: user);
  });

  test('stores a primitive value', () async {
    await ForceUpdateSetting()(
      CallSetting.mobileNumber,
      TestFactory.mobileNumber,
    );

    expect(
      user.settings.get(CallSetting.mobileNumber),
      TestFactory.mobileNumber,
    );
  });

  test('stores a value with a json converter', () async {
    final number = TestFactory.outgoingNumber();

    await ForceUpdateSetting()<OutgoingNumber>(
      CallSetting.outgoingNumber,
      number,
    );

    expect(user.settings.get(CallSetting.outgoingNumber), number);
  });

  test('does not apply side effects', () async {
    final auth = MockAuthRepository();
    registerMock<AuthRepository>(auth);

    await ForceUpdateSetting()(
      CallSetting.mobileNumber,
      TestFactory.mobileNumber,
    );

    verifyZeroInteractions(auth);
  });
}
