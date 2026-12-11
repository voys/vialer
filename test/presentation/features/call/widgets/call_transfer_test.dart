import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/clipboard/clipboard_repository.dart';
import 'package:vialer/data/repositories/colltacts/contact_repository.dart';
import 'package:vialer/data/repositories/metrics/metrics.dart';
import 'package:vialer/data/repositories/relations/colleagues/colleagues_repository.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/domain/usecases/colltacts/shared_contacts/get_shared_contacts.dart';
import 'package:vialer/presentation/features/call/widgets/call_transfer.dart';
import 'package:vialer/presentation/shared/controllers/connectivity_checker/cubit.dart';
import 'package:vialer/presentation/util/pigeon.dart';

import '../../../../mocks.dart';
import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../../../../utils/widget_test_wrapper.dart';
import '../fakes.dart';

void main() {
  late MockMetricsRepository metrics;
  late List<String> targets;

  setUp(() async {
    targets = [];
    await registerInMemoryStorage(user: TestFactory.user());
    registerEventBus();
    metrics = MockMetricsRepository();
    registerMock<MetricsRepository>(metrics);
    registerMock<ContactRepository>(MockContactRepository());
    registerMock<ColleaguesRepository>(MockColleaguesRepository());
    registerMock<GetSharedContactsUseCase>(MockGetSharedContactsUseCase());

    final permissions = MockPermissionRepository();
    registerMock<PermissionRepository>(permissions);
    when(
      permissions.getPermissionStatus(any),
    ).thenAnswer((_) async => PermissionStatus.denied);

    final clipboard = MockClipboardRepository();
    registerMock<ClipboardRepository>(clipboard);
    when(clipboard.hasPhoneNumberInClipboard()).thenAnswer((_) async => false);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
          'dev.flutter.pigeon.vialer.Tones.playForDigit',
          (_) async => Tones.pigeonChannelCodec.encodeMessage([null]),
        );
  });

  Future<void> openTransfer(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1170, 2532)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpLocalizedWidget(const Text('Call'));
    unawaited(
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider<ConnectivityCheckerCubit>(
            create: (_) => FakeConnectivityCheckerCubit(),
            child: Scaffold(
              body: CallTransfer(
                activeCall: TestFactory.voipCall(
                  remotePartyHeading: 'Jan Jansen',
                ),
                onTransferTargetSelected: targets.add,
                onContactsButtonPressed: () {},
                onCloseButtonPressed: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> dial(WidgetTester tester, String number) async {
    for (final digit in number.split('')) {
      await tester.tap(find.text(digit).last);
      await tester.pump();
    }
  }

  final transferButton = find.byIcon(
    FontAwesomeIcons.arrowRightArrowLeft.data,
  );

  testWidgets('says who is being transferred', (tester) async {
    await openTransfer(tester);

    expect(
      find.text('Transferring Jan Jansen to', findRichText: true),
      findsOneWidget,
    );
    verify(metrics.track('call-transfer-ui-presented')).called(1);
  });

  testWidgets('transfers to the dialled number', (tester) async {
    await openTransfer(tester);

    await dial(tester, '245');
    await tester.tap(transferButton);
    await tester.pump();

    expect(targets, ['245']);
    verify(
      metrics.track('call-transfer-initiated', {'via': 'dialer'}),
    ).called(1);
  });

  testWidgets('the close button goes back to the call', (tester) async {
    await openTransfer(tester);

    await tester.tap(find.byIcon(FontAwesomeIcons.xmark.data));
    await tester.pumpAndSettle();

    expect(find.byType(CallTransfer), findsNothing);
    expect(find.text('Call'), findsOneWidget);
    expect(targets, isEmpty);
  });
}
