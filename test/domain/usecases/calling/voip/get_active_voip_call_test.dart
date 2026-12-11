import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/voip/get_active_voip_call.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('returns the active call', () {
    final call = TestFactory.voipCall();
    final voip = registerMock<VoipRepository>(MockVoipRepository());
    when(voip.activeCall).thenAnswer((_) async => call);

    expect(GetActiveVoipCall()(), completion(call));
  });

  test('returns null when there is no active call', () {
    registerMock<VoipRepository>(MockVoipRepository());

    expect(GetActiveVoipCall()(), completion(isNull));
  });
}
