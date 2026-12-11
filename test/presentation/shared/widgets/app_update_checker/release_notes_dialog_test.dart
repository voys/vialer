import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/shared/widgets/app_update_checker/release_notes_dialog.dart';

import '../../../../test_factory.dart';
import '../../../../utils/widget_test_wrapper.dart';

void main() {
  // Tests run on a desktop host, so notes for iOS are the ones filtered out.
  Future<void> pumpDialog(WidgetTester tester, String releaseNotes) =>
      tester.pumpLocalizedWidget(
        ReleaseNotesDialog(releaseNotes: releaseNotes, version: '7.12.0'),
      );

  testWidgets('shows the app name and version', (tester) async {
    final brand = TestFactory.brand();
    await tester.pumpLocalizedWidget(
      const ReleaseNotesDialog(releaseNotes: '- Fixed', version: '7.12.0'),
      brand: brand,
    );

    expect(find.text("What's new in ${brand.appName}?"), findsOneWidget);
    expect(find.text('Version 7.12.0'), findsOneWidget);
  });

  testWidgets('shows each note as a bullet', (tester) async {
    await pumpDialog(tester, '- Fixed a crash\n- Improved calling');

    expect(find.text('• Fixed a crash'), findsOneWidget);
    expect(find.text('• Improved calling'), findsOneWidget);
  });

  testWidgets('skips empty lines', (tester) async {
    await pumpDialog(tester, '- Fixed a crash\n\n\n- Improved calling\n');

    expect(find.textContaining('•'), findsNWidgets(2));
  });

  testWidgets('hides notes for the other platform', (tester) async {
    await pumpDialog(tester, '- Fixed a crash\n- iOS: Fixed CallKit');

    expect(find.textContaining('CallKit'), findsNothing);
    expect(find.text('• Fixed a crash'), findsOneWidget);
  });

  testWidgets('hides notes for the other platform in any case', (
    tester,
  ) async {
    await pumpDialog(tester, '- IOS: Fixed CallKit\n- ios: Fixed audio');

    expect(find.textContaining('CallKit'), findsNothing);
    expect(find.textContaining('audio'), findsNothing);
  });

  testWidgets('shows notes for this platform without the prefix', (
    tester,
  ) async {
    await pumpDialog(tester, '- Android: Fixed calls');

    expect(find.textContaining('Fixed calls'), findsOneWidget);
    expect(find.textContaining('Android'), findsNothing);
  });

  testWidgets('says there are no changes when all notes are for the other '
      'platform', (tester) async {
    await pumpDialog(tester, '- iOS: Fixed CallKit');

    expect(
      find.text('• There are no changes for this platform.'),
      findsOneWidget,
    );
  });

  testWidgets('says there are no changes without notes', (tester) async {
    await pumpDialog(tester, '');

    expect(
      find.text('• There are no changes for this platform.'),
      findsOneWidget,
    );
  });

  testWidgets('closes when pressing close', (tester) async {
    final context = await tester.pumpLocalizedWidget(const SizedBox());

    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) =>
            const ReleaseNotesDialog(releaseNotes: '- Fixed', version: '1'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ReleaseNotesDialog), findsOneWidget);

    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();

    expect(find.byType(ReleaseNotesDialog), findsNothing);
  });
}
