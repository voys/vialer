import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:vialer/data/models/onboarding/step.dart';
import 'package:vialer/data/models/user/permissions/permission.dart';
import 'package:vialer/data/models/user/permissions/permission_status.dart';
import 'package:vialer/data/repositories/user/permissions/permission_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/features/onboarding/pages/info/info_page.dart';
import 'package:vialer/presentation/features/onboarding/pages/permission/phone/phone_perimission_page.dart';
import 'package:vialer/presentation/shared/widgets/caller.dart';

import '../../../../../../mocks.dart';
import '../../../helpers.dart';

void main() {
  late MockPermissionRepository permissions;
  late MockCallerCubit caller;

  setUp(() async {
    await registerOnboardingDependencies();
    permissions =
        dependencyLocator<PermissionRepository>() as MockPermissionRepository;
    caller = MockCallerCubit();
  });

  Future<void> pumpAndContinue(WidgetTester tester) async {
    await tester.pumpOnboardingStep(
      BlocProvider<CallerCubit>.value(
        value: caller,
        child: const PhonePermissionPage(),
      ),
      step: OnboardingStep.phonePermission,
    );
    // Lets the page finish focusing its header for screen readers.
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(InfoPage.keys.continueButton));
    await tester.pumpAndSettle();
  }

  testWidgets('lets the caller know it can call once granted', (tester) async {
    when(
      permissions.requestPermission(Permission.phone),
    ).thenAnswer((_) async => PermissionStatus.granted);

    await pumpAndContinue(tester);

    expect(find.text('Phone permission'), findsOneWidget);
    verify(caller.notifyCanCall()).called(1);
  });

  testWidgets('does not let the caller know when denied', (tester) async {
    when(
      permissions.requestPermission(Permission.phone),
    ).thenAnswer((_) async => PermissionStatus.denied);

    await pumpAndContinue(tester);

    verifyNever(caller.notifyCanCall());
  });
}
