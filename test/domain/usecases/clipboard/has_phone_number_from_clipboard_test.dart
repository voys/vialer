import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/clipboard/clipboard_repository.dart';
import 'package:vialer/domain/usecases/clipboard/has_phone_number_from_clipboard.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  for (final hasNumber in [true, false]) {
    test('returns $hasNumber when the clipboard says $hasNumber', () async {
      final clipboard = MockClipboardRepository();
      registerMock<ClipboardRepository>(clipboard);
      when(
        clipboard.hasPhoneNumberInClipboard(),
      ).thenAnswer((_) async => hasNumber);

      expect(await HasPhoneNumberFromClipboardUseCase()(), hasNumber);
      verifyNever(clipboard.getClipboardText());
    });
  }
}
