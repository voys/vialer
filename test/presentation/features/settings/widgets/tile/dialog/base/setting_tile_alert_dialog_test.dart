import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/features/settings/widgets/tile/dialog/base/setting_tile_alert_dialog.dart';

import '../../../../../../../utils/widget_test_wrapper.dart';

void main() {
  Future<Future<String?>> showSettingDialog(
    WidgetTester tester, {
    String? currentValue = 'value',
    String? description,
    bool showCancelButton = true,
    bool showSaveButton = true,
    bool canSave = true,
  }) async {
    await tester.pumpLocalizedWidget(const SizedBox());
    final result = showDialog<String>(
      context: tester.element(find.byType(SizedBox)),
      builder: (_) => SettingTileAlertDialog<String>(
        title: 'Title',
        description: description,
        content: const Text('Content'),
        currentValue: currentValue,
        showCancelButton: showCancelButton,
        showSaveButton: showSaveButton,
        canSave: canSave,
      ),
    );
    await tester.pumpAndSettle();
    return result;
  }

  VoidCallback? onSave(WidgetTester tester) => tester
      .widget<TextButton>(find.widgetWithText(TextButton, 'Save'))
      .onPressed;

  testWidgets('shows the title, description and content', (tester) async {
    await showSettingDialog(tester, description: 'Description');

    expect(find.text('Title'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
    expect(find.text('Content'), findsOneWidget);
  });

  testWidgets('returns the current value when saved', (tester) async {
    final result = await showSettingDialog(tester);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(await result, 'value');
  });

  testWidgets('returns nothing when cancelled', (tester) async {
    final result = await showSettingDialog(tester);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(await result, isNull);
  });

  testWidgets('cannot save without a value', (tester) async {
    await showSettingDialog(tester, currentValue: null);

    expect(onSave(tester), isNull);
  });

  testWidgets('cannot save when told so', (tester) async {
    await showSettingDialog(tester, canSave: false);

    expect(onSave(tester), isNull);
  });

  testWidgets('can hide both buttons', (tester) async {
    await showSettingDialog(
      tester,
      showCancelButton: false,
      showSaveButton: false,
    );

    expect(find.text('Save'), findsNothing);
    expect(find.text('Cancel'), findsNothing);
  });
}
