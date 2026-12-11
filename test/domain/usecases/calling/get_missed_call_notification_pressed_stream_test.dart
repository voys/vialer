import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/calling/voip/voip.dart';
import 'package:vialer/domain/usecases/calling/get_missed_call_notification_pressed_stream.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  test('emits the presses of the missed call notification', () {
    final voip = registerMock<VoipRepository>(MockVoipRepository());
    when(
      voip.missedCallNotificationPresses,
    ).thenAnswer((_) => Stream.fromIterable([true, true]));

    expect(
      GetMissedCallNotificationPressedStream()(),
      emitsInOrder([true, true, emitsDone]),
    );
  });
}
