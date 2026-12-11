import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/voip/begin_transfer.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('begins a transfer to the given number', () async {
    final voip = registerMock<VoipRepository>(MockVoipRepository());

    await BeginTransferUseCase()(number: TestFactory.mobileNumber);

    verify(voip.beginTransfer(TestFactory.mobileNumber)).called(1);
  });
}
