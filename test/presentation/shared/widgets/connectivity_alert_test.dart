import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/connectivity/connectivity_type.dart';
import 'package:vialer/data/repositories/user/connectivity/connectivity.dart';
import 'package:vialer/presentation/shared/widgets/connectivity_alert.dart';
import 'package:vialer/presentation/shared/widgets/connectivity_checker.dart';

import '../../../mocks.dart';
import '../../../utils/dependency_locator.dart';
import '../../../utils/widget_test_wrapper.dart';

void main() {
  late MockConnectivityRepository connectivity;
  late StreamController<ConnectivityType> statusStream;

  const message =
      "You don't seem to be connected to the internet. Please check your WiFi "
      'or mobile data connection and try again.';

  setUp(() {
    statusStream = StreamController<ConnectivityType>.broadcast();
    connectivity = MockConnectivityRepository();
    registerMock<ConnectivityRepository>(connectivity);
    when(connectivity.statusStream).thenAnswer((_) => statusStream.stream);
    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.wifi);
  });

  tearDown(() => statusStream.close());

  Future<void> pumpAlert(WidgetTester tester) async {
    await tester.pumpLocalizedWidget(
      ConnectivityChecker.create(
        child: const ConnectivityAlert(child: Text('child')),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows its child', (tester) async {
    await pumpAlert(tester);

    expect(find.text('child'), findsOneWidget);
  });

  testWidgets('shows nothing while connected', (tester) async {
    await pumpAlert(tester);

    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('shows a snack bar when offline from the start', (tester) async {
    when(
      connectivity.currentType,
    ).thenAnswer((_) async => ConnectivityType.none);

    await pumpAlert(tester);
    await tester.pumpAndSettle();

    expect(find.text(message), findsOneWidget);
  });

  testWidgets('shows a snack bar when the connection is lost', (tester) async {
    await pumpAlert(tester);

    statusStream.add(ConnectivityType.none);
    await tester.pumpAndSettle();

    expect(find.text(message), findsOneWidget);
  });

  testWidgets('keeps showing the snack bar while offline', (tester) async {
    await pumpAlert(tester);

    statusStream.add(ConnectivityType.none);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(hours: 1));

    expect(find.text(message), findsOneWidget);
  });

  testWidgets('hides the snack bar when the connection is back', (
    tester,
  ) async {
    await pumpAlert(tester);

    statusStream.add(ConnectivityType.none);
    await tester.pumpAndSettle();
    statusStream.add(ConnectivityType.wifi);
    await tester.pumpAndSettle();

    expect(find.text(message), findsNothing);
  });

  testWidgets('shows a single snack bar when going offline repeatedly', (
    tester,
  ) async {
    await pumpAlert(tester);

    statusStream
      ..add(ConnectivityType.none)
      ..add(ConnectivityType.none);
    await tester.pumpAndSettle();

    final messenger = tester.state<ScaffoldMessengerState>(
      find.byType(ScaffoldMessenger),
    );
    messenger.hideCurrentSnackBar();
    await tester.pumpAndSettle();

    expect(find.text(message), findsNothing);
  });
}
