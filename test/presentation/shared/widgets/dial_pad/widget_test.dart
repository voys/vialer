import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/presentation/shared/widgets/connectivity_checker.dart';
import 'package:vialer/presentation/shared/widgets/dial_pad/key_input.dart';
import 'package:vialer/presentation/shared/widgets/dial_pad/keypad.dart';
import 'package:vialer/presentation/shared/widgets/dial_pad/widget.dart';

import '../../../../mocks.dart';
import '../../../../utils/dependency_locator.dart';
import '../../../../utils/widget_test_wrapper.dart';

void main() {
  late StreamController<ConnectivityType> statusStream;
  late TextEditingController controller;

  setUp(() {
    statusStream = StreamController<ConnectivityType>.broadcast();
    final connectivity = MockConnectivityRepository();
    registerMock<ConnectivityRepository>(connectivity);
    when(connectivity.statusStream).thenAnswer((_) => statusStream.stream);
    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.wifi);
    controller = TextEditingController();
  });

  tearDown(() async {
    controller.dispose();
    await statusStream.close();
  });

  Future<void> pumpDialPad(
    WidgetTester tester, {
    bool canDelete = true,
    VoidCallback? onDeleteAll,
  }) async {
    await tester.pumpLocalizedWidget(
      ConnectivityChecker.create(
        child: DialPad(
          controller: controller,
          canDelete: canDelete,
          onDeleteAll: onDeleteAll,
          bottomLeftButton: const Text('left'),
          bottomCenterButton: const Text('call'),
          bottomRightButton: const Text('right'),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows the input, keypad and bottom buttons', (tester) async {
    await pumpDialPad(tester);

    expect(find.byType(KeyInput), findsOneWidget);
    expect(find.byType(Keypad), findsOneWidget);
    expect(find.text('left'), findsOneWidget);
    expect(find.text('call'), findsOneWidget);
    expect(find.text('right'), findsOneWidget);
  });

  testWidgets('enters tapped digits in the input', (tester) async {
    await pumpDialPad(tester);

    await tester.tap(find.widgetWithText(KeypadValueButton, '1'));
    await tester.tap(find.widgetWithText(KeypadValueButton, '2'));
    await tester.pump();

    expect(controller.text, '12');
    expect(find.widgetWithText(KeyInput, '12'), findsOneWidget);
  });

  testWidgets('shares the cursor between keypad and delete button', (
    tester,
  ) async {
    controller.value = const TextEditingValue(
      text: '1234',
      selection: TextSelection.collapsed(offset: 2),
    );
    await pumpDialPad(tester);

    await tester.tap(find.widgetWithText(KeypadValueButton, '9'));
    await tester.pump();
    await tester.tap(find.byType(InkResponse).first);
    await tester.pump();

    expect(controller.text, '1234');
    expect(controller.selection, const TextSelection.collapsed(offset: 2));
  });

  testWidgets('passes on long press deletes', (tester) async {
    var deletedAll = false;
    controller.text = '1234';
    await pumpDialPad(tester, onDeleteAll: () => deletedAll = true);

    await tester.longPress(find.byType(InkResponse).first);
    await tester.pump();

    expect(controller.text, isEmpty);
    expect(deletedAll, isTrue);
  });

  testWidgets('keeps the input when deleting is not allowed', (tester) async {
    controller.text = '1234';
    await pumpDialPad(tester, canDelete: false);

    await tester.tap(find.byType(InkResponse).first);
    await tester.pump();

    expect(controller.text, '1234');
  });
}
