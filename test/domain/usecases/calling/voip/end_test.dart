import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/voip/end.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test('ends the call', () async {
    final voip = registerMock<VoipRepository>(MockVoipRepository());

    await EndVoipCallUseCase()();

    verify(voip.endCall()).called(1);
  });

  test('passes on a failure to end the call', () {
    final voip = registerMock<VoipRepository>(MockVoipRepository());
    when(voip.endCall()).thenAnswer((_) async => throw Exception('no call'));

    expect(EndVoipCallUseCase()(), throwsException);
  });
}
