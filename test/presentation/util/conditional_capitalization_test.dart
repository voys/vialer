import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/presentation/util/conditional_capitalization.dart';

void main() {
  Future<BuildContext> pumpForPlatform(
    WidgetTester tester,
    TargetPlatform platform,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      Theme(
        data: ThemeData(platform: platform),
        child: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    return context;
  }

  testWidgets('capitalizes on Android', (tester) async {
    final context = await pumpForPlatform(tester, TargetPlatform.android);

    expect('Call back'.toUpperCaseIfAndroid(context), 'CALL BACK');
  });

  testWidgets('keeps the casing on iOS', (tester) async {
    final context = await pumpForPlatform(tester, TargetPlatform.iOS);

    expect('Call back'.toUpperCaseIfAndroid(context), 'Call back');
  });
}
