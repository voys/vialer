import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/repositories/clipboard/clipboard_repository.dart';
import 'package:vialer/presentation/shared/controllers/dial_pad/riverpod.dart';
import 'package:vialer/presentation/shared/controllers/dial_pad/state.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';

void main() {
  late MockClipboardRepository clipboard;
  late ProviderContainer container;

  setUp(() {
    clipboard = MockClipboardRepository();
    registerMock<ClipboardRepository>(clipboard);
    container = ProviderContainer();
  });

  tearDown(() => container.dispose());

  ClipboardState state() => container.read(clipboardProvider);
  Clipboard notifier() => container.read(clipboardProvider.notifier);

  test('starts out in the initial state', () {
    expect(state(), const ClipboardState.initial());
  });

  group('getPhoneNumberFromClipboard', () {
    test('is loading while the clipboard is read', () async {
      when(clipboard.getClipboardText()).thenAnswer((_) async => '0612345678');

      final future = notifier().getPhoneNumberFromClipboard();

      expect(state(), const ClipboardState.loading());

      await future;
    });

    test('succeeds with the sanitized number', () async {
      when(
        clipboard.getClipboardText(),
      ).thenAnswer((_) async => '+31 (6) 12-34-56-78');

      await notifier().getPhoneNumberFromClipboard();

      expect(state(), const ClipboardState.success('0031612345678'));
    });

    test('is unavailable when the clipboard is empty', () async {
      when(clipboard.getClipboardText()).thenAnswer((_) async => null);

      await notifier().getPhoneNumberFromClipboard();

      expect(state(), const ClipboardState.unavailable());
    });

    test('is unavailable when the clipboard holds no number', () async {
      when(clipboard.getClipboardText()).thenAnswer((_) async => 'hello');

      await notifier().getPhoneNumberFromClipboard();

      expect(state(), const ClipboardState.unavailable());
    });
  });

  group('hasPhoneNumberFromClipboard', () {
    test('reports a phone number in the clipboard', () async {
      when(clipboard.hasPhoneNumberInClipboard()).thenAnswer((_) async => true);

      await notifier().hasPhoneNumberFromClipboard();

      expect(state(), const ClipboardState.hasPhoneNumber());
    });

    test('is unavailable when there is no phone number', () async {
      when(
        clipboard.hasPhoneNumberInClipboard(),
      ).thenAnswer((_) async => false);

      await notifier().hasPhoneNumberFromClipboard();

      expect(state(), const ClipboardState.unavailable());
    });
  });

  test('keeps its state while nothing listens to it', () async {
    when(clipboard.hasPhoneNumberInClipboard()).thenAnswer((_) async => true);
    await notifier().hasPhoneNumberFromClipboard();

    await container.pump();

    expect(state(), const ClipboardState.hasPhoneNumber());
  });
}
