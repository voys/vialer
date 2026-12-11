import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/voip/launch_ios_audio_route_picker.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  test(
    'refuses to launch the picker outside of iOS',
    () async {
      final voip = registerMock<VoipRepository>(MockVoipRepository());

      await expectLater(
        LaunchIOSAudioRoutePickerUseCase()(),
        throwsA(isA<AssertionError>()),
      );

      verifyNever(voip.launchAudioRoutePicker());
    },
    skip: Platform.isIOS,
  );
}
