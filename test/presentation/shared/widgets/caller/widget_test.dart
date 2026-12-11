import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vialer/data/models/calling/call_failure_reason.dart';
import 'package:vialer/presentation/resources/localizations.dart';
import 'package:vialer/presentation/resources/theme.dart';
import 'package:vialer/presentation/shared/widgets/brand_provider/widget.dart';
import 'package:vialer/presentation/shared/widgets/caller.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../../controllers/caller/caller_dependencies.dart';

void main() {
  late List<String> callScreenBehaviorCalls;

  setUp(() async {
    await registerInMemoryStorage(user: TestFactory.user());
    CallerDependencies().register();

    callScreenBehaviorCalls = [];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final method in ['enable', 'disable']) {
      messenger.setMockMessageHandler(
        'dev.flutter.pigeon.vialer.CallScreenBehavior.$method',
        (_) async {
          callScreenBehaviorCalls.add(method);
          return const StandardMessageCodec().encodeMessage(<Object?>[]);
        },
      );
    }
  });

  final navigatorKey = GlobalKey<NavigatorState>();

  // The app places Caller above the MaterialApp and hands it the navigator
  // key, so the tree is built the same way here.
  Future<CallerCubit> pumpCaller(WidgetTester tester) async {
    await tester.pumpWidget(
      BrandProvider(
        brand: TestFactory.brand(),
        child: Builder(
          builder: (context) => Caller.create(
            navigatorKey: navigatorKey,
            child: MaterialApp(
              navigatorKey: navigatorKey,
              theme: context.brand.theme.themeData,
              localizationsDelegates: const [
                VialerLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              builder: (context, child) =>
                  // ignore: deprecated_member_use
                  MaterialUiCompatibilityBridge(child: child!),
              home: const Text('home'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    return tester.element(find.byType(MaterialApp)).read<CallerCubit>();
  }

  void emit(CallerCubit cubit, CallerState state) =>
      // ignore: invalid_use_of_protected_member
      cubit.emit(state);

  testWidgets('shows its child', (tester) async {
    await pumpCaller(tester);

    expect(find.text('home'), findsOneWidget);
  });

  group('when starting a VoIP call fails', () {
    for (final (reason, message) in [
      (CallFailureReason.invalidCallState, 'Invalid call state.'),
      (
        CallFailureReason.noConnectivity,
        'No internet connection. Are you connected to the internet?',
      ),
      (CallFailureReason.inCall, 'You are already in a call.'),
      (
        CallFailureReason.rejectedByAndroidTelecomFramework,
        'Rejected by Android.',
      ),
      (CallFailureReason.rejectedByCallKit, 'Rejected by iOS.'),
      (
        CallFailureReason.unableToRegister,
        'Unable to do a SIP registration.',
      ),
    ]) {
      testWidgets('explains ${reason.name}', (tester) async {
        final cubit = await pumpCaller(tester);

        emit(
          cubit,
          StartingCallFailed.because(
            reason,
            origin: CallOrigin.dialer,
            isVoip: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('An error occurred'), findsWidgets);
        expect(find.text(message), findsWidgets);
      });
    }

    testWidgets('names the app when microphone permission is missing', (
      tester,
    ) async {
      final cubit = await pumpCaller(tester);

      emit(
        cubit,
        StartingCallFailed.because(
          CallFailureReason.noMicrophonePermission,
          origin: CallOrigin.dialer,
          isVoip: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'No microphone permission. Please give '
          '${TestFactory.brand().appName} permission to use the microphone.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('closes the dialog when pressing OK', (tester) async {
      final cubit = await pumpCaller(tester);

      emit(
        cubit,
        StartingCallFailed.because(
          CallFailureReason.inCall,
          origin: CallOrigin.dialer,
          isVoip: true,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();

      expect(find.text('You are already in a call.'), findsNothing);
      expect(find.text('home'), findsOneWidget);
    });
  });

  group('call screen', () {
    testWidgets('may not show over the lock screen when not in a call', (
      tester,
    ) async {
      final cubit = await pumpCaller(tester);

      emit(cubit, const CanCall());
      await tester.pump();

      expect(callScreenBehaviorCalls.last, 'disable');
    });

    testWidgets('may show over the lock screen while in a call', (
      tester,
    ) async {
      final cubit = await pumpCaller(tester);

      emit(cubit, const Calling(origin: CallOrigin.dialer, voip: null));
      await tester.pump();

      expect(callScreenBehaviorCalls.last, 'enable');
    });
  });

  group('when the app resumes during a call-through call', () {
    testWidgets('keeps calling the first time', (tester) async {
      final cubit = await pumpCaller(tester);
      emit(cubit, const Calling(origin: CallOrigin.dialer, voip: null));
      await tester.pump();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(cubit.state, isA<Calling>());
    });

    testWidgets('finishes the call the second time', (tester) async {
      final cubit = await pumpCaller(tester);
      emit(cubit, const Calling(origin: CallOrigin.dialer, voip: null));
      await tester.pump();

      for (var i = 0; i < 2; i++) {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.paused,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
      }

      expect(cubit.state, isA<FinishedCalling>());
    });
  });
}
