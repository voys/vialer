import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/feedback/survey/survey.dart';
import 'package:vialer/data/models/feedback/survey/survey_trigger.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/repositories/legacy/storage.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';
import 'package:vialer/presentation/shared/controllers/caller/cubit.dart';
import 'package:vialer/presentation/shared/controllers/survey_triggerer/cubit.dart';

import '../../../../test_factory.dart';
import '../../../../utils/dependency_locator.dart';
import '../caller/caller_dependencies.dart';

void main() {
  late StorageRepository storage;
  late CallerCubit caller;

  setUp(() async {
    storage = await registerInMemoryStorage(user: TestFactory.user());
    CallerDependencies().register();
    caller = CallerCubit();
    storage.appRatingSurveyActionCount =
        AfterAnAmountOfActionsOnAppLaunchTrigger.actionsCount;
  });

  tearDown(() => caller.close());

  /// The trigger is random once all conditions are met, so we check enough
  /// times to practically always trigger it, starting fresh each time.
  Future<SurveyTriggererState> checkRepeatedly() async {
    for (var i = 0; i < 50; i++) {
      final cubit = SurveyTriggererCubit(caller);
      await cubit.check();
      await cubit.close();
      if (cubit.state is SurveyTriggered) return cubit.state;
    }
    return const SurveyNotTriggered();
  }

  test('starts out not triggered', () async {
    final cubit = SurveyTriggererCubit(caller);

    expect(cubit.state, const SurveyNotTriggered());

    await cubit.close();
  });

  test(
    'triggers the app rating survey once enough actions were done',
    () async {
      expect(
        await checkRepeatedly(),
        const SurveyTriggered(
          SurveyId.appRating,
          AfterAnAmountOfActionsOnAppLaunchTrigger(),
        ),
      );
    },
  );

  test('marks the survey as shown and resets the action count', () async {
    await checkRepeatedly();

    expect(storage.appRatingSurveyActionCount, 0);
    expect(
      DateTime.now().difference(storage.appRatingSurveyShownTime!),
      lessThan(const Duration(minutes: 1)),
    );
  });

  test('triggers when the last survey was long enough ago', () async {
    storage.appRatingSurveyShownTime = DateTime.now().subtract(
      AfterAnAmountOfActionsOnAppLaunchTrigger.timePassedSinceLastSurvey +
          const Duration(minutes: 1),
    );

    expect(await checkRepeatedly(), isA<SurveyTriggered>());
  });

  test('does not trigger with too few actions', () async {
    storage.appRatingSurveyActionCount =
        AfterAnAmountOfActionsOnAppLaunchTrigger.actionsCount - 1;

    expect(await checkRepeatedly(), const SurveyNotTriggered());
    expect(
      storage.appRatingSurveyActionCount,
      AfterAnAmountOfActionsOnAppLaunchTrigger.actionsCount - 1,
    );
  });

  test('does not trigger when no actions were counted yet', () async {
    storage.appRatingSurveyActionCount = null;

    expect(await checkRepeatedly(), const SurveyNotTriggered());
  });

  test('does not trigger when a survey was shown recently', () async {
    storage.appRatingSurveyShownTime = DateTime.now().subtract(
      const Duration(days: 27),
    );

    expect(await checkRepeatedly(), const SurveyNotTriggered());
    expect(
      storage.appRatingSurveyActionCount,
      AfterAnAmountOfActionsOnAppLaunchTrigger.actionsCount,
    );
  });

  test('does not trigger when surveys are turned off', () async {
    await dependencyLocator<SettingsRepository>().change(
      AppSetting.showSurveys,
      false,
    );

    expect(await checkRepeatedly(), const SurveyNotTriggered());
  });

  test('does not trigger during a call', () async {
    // ignore: invalid_use_of_protected_member
    caller.emit(const PreparingCall());

    expect(await checkRepeatedly(), const SurveyNotTriggered());
    expect(storage.appRatingSurveyShownTime, isNull);
  });
}
