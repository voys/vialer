import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/voip/hold.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('puts the call on hold without toggling', () async {
    final voip = registerMock<VoipRepository>(MockVoipRepository());

    await HoldVoipCallUseCase()();

    verify(voip.hold()).called(1);
    verifyNever(voip.toggleHold());
  });
}
