import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/voip/answer_voip_call.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('answers the incoming call', () async {
    final voip = registerMock<VoipRepository>(MockVoipRepository());

    await AnswerVoipCallUseCase()();

    verify(voip.answerCall()).called(1);
  });
}
