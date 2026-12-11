import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/clipboard/clipboard_repository.dart';
import 'package:vialer/domain/usecases/clipboard/get_phone_number_from_clipboard.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';

void main() {
  late MockClipboardRepository clipboard;

  setUp(() {
    clipboard = MockClipboardRepository();
    registerMock<ClipboardRepository>(clipboard);
  });

  Future<String?> numberFromClipboard(String? text) {
    when(clipboard.getClipboardText()).thenAnswer((_) async => text);
    return GetPhoneNumberFromClipboardUseCase()();
  }

  test('returns null for an empty clipboard', () async {
    expect(await numberFromClipboard(null), isNull);
  });

  test('returns null for blank text', () async {
    expect(await numberFromClipboard(''), isNull);
    expect(await numberFromClipboard('  '), isNull);
  });

  test('returns a plain number as is', () async {
    expect(await numberFromClipboard('0612345678'), '0612345678');
  });

  test('replaces a leading plus with 00', () async {
    expect(await numberFromClipboard('+31612345678'), '0031612345678');
  });

  test('strips spaces, dashes and parentheses', () async {
    expect(
      await numberFromClipboard('+31 (0)6-1234 5678'),
      '00310612345678',
    );
    expect(await numberFromClipboard('020 - 123 45 67'), '0201234567');
  });

  test('returns null for text that is not a number', () async {
    expect(await numberFromClipboard('call me'), isNull);
    expect(await numberFromClipboard('06-CALL-ME'), isNull);
    expect(await numberFromClipboard('(-)'), isNull);
  });
}
