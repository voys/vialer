import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/voip/send_voip_dtmf.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  for (final dtmf in ['1', '*', '#', '0']) {
    test('sends the "$dtmf" tone unchanged', () async {
      final voip = registerMock<VoipRepository>(MockVoipRepository());

      await SendVoipDtmfUseCase()(dtmf: dtmf);

      verify(voip.sendDtmf(dtmf)).called(1);
    });
  }
}
