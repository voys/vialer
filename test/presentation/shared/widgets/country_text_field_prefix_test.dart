import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/onboarding/country.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/shared/widgets/country_text_field_prefix.dart';

import '../../../test_factory.dart';
import '../../../utils/widget_test_wrapper.dart';

void main() {
  late FocusNode focusNode;
  late TextEditingController controller;
  late List<Country> selected;

  final netherlands = TestFactory.country();
  final belgium = TestFactory.country(
    name: 'Belgium',
    isoCode: 'BE',
    callingCode: '32',
  );

  setUp(() {
    focusNode = FocusNode();
    controller = TextEditingController();
    selected = [];
  });

  tearDown(() {
    focusNode.dispose();
    controller.dispose();
  });

  Future<BuildContext> pumpPrefix(
    WidgetTester tester, {
    Country? currentCountry,
  }) => tester.pumpLocalizedWidget(
    Column(
      children: [
        TextField(focusNode: focusNode, controller: controller),
        CountryTextFieldPrefix(
          currentCountry: currentCountry,
          onCountrySelected: selected.add,
          countries: [netherlands, belgium],
          focusNode: focusNode,
          controller: controller,
        ),
      ],
    ),
  );

  testWidgets('shows the flag of the current country', (tester) async {
    await pumpPrefix(tester, currentCountry: belgium);

    expect(find.text(belgium.flag), findsOneWidget);
  });

  testWidgets('shows the brand icon without a current country', (
    tester,
  ) async {
    final context = await pumpPrefix(tester);

    expect(find.byIcon(context.brand.icon), findsOneWidget);
  });

  testWidgets('lists all countries when pressed', (tester) async {
    await pumpPrefix(tester, currentCountry: netherlands);

    await tester.tap(find.byType(MaterialButton));
    await tester.pumpAndSettle();

    expect(find.text('Netherlands (+31)'), findsOneWidget);
    expect(find.text('Belgium (+32)'), findsOneWidget);
  });

  testWidgets('selects a country and closes the list', (tester) async {
    await pumpPrefix(tester, currentCountry: netherlands);

    await tester.tap(find.byType(MaterialButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Belgium (+32)'));
    await tester.pumpAndSettle();

    expect(selected, [belgium]);
    expect(find.text('Belgium (+32)'), findsNothing);
  });

  testWidgets('takes the focus from the text field while choosing', (
    tester,
  ) async {
    await pumpPrefix(tester, currentCountry: netherlands);
    focusNode.requestFocus();
    await tester.pump();

    await tester.tap(find.byType(MaterialButton));
    await tester.pump();

    expect(focusNode.hasFocus, isFalse);
    expect(focusNode.canRequestFocus, isFalse);

    await tester.pump(const Duration(milliseconds: 100));

    expect(focusNode.canRequestFocus, isTrue);
  });
}
