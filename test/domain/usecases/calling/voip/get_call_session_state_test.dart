import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/voip/get_call_session_state.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('returns the session state of the calls', () {
    final state = TestFactory.callSessionState();
    final voip = registerMock<VoipRepository>(MockVoipRepository());
    when(voip.sessionState).thenAnswer((_) async => state);

    expect(GetCallSessionState()(), completion(state));
  });
}
