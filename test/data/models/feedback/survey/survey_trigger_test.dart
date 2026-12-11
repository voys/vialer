import 'package:flutter_test/flutter_test.dart';
import 'package:vialer/data/models/feedback/survey/survey_trigger.dart';
import 'package:vialer/data/models/user/settings/app_setting.dart';
import 'package:vialer/data/repositories/user/settings/settings_repository.dart';
import 'package:vialer/dependency_locator.dart';

import '../../../../utils/dependency_locator.dart';

void main() {
  // The trigger name is sent to the server, so it must not change.
  test('toJson is the class name in kebab case without "Trigger"', () {
    expect(
      const AfterAnAmountOfActionsOnAppLaunchTrigger().toJson(),
      'after-an-amount-of-actions-on-app-launch',
    );
  });

  group('AfterAnAmountOfActionsOnAppLaunchTrigger.isTriggered', () {
    late SettingsRepository settings;

    setUp(() async {
      await registerInMemoryStorage();
      settings = dependencyLocator<SettingsRepository>();
    });

    bool isTriggered({
      int actionsCount = 20,
      Duration? timeSinceLastSurvey,
    }) => AfterAnAmountOfActionsOnAppLaunchTrigger.isTriggered(
      settings: settings,
      actionsCount: actionsCount,
      timeSinceLastSurvey: timeSinceLastSurvey,
    );

    test('is never triggered when surveys are turned off', () async {
      await settings.change(AppSetting.showSurveys, false);

      for (var i = 0; i < 50; i++) {
        expect(isTriggered(actionsCount: 1000), isFalse);
      }
    });

    test('is never triggered with fewer than 20 actions', () {
      for (var i = 0; i < 50; i++) {
        expect(isTriggered(actionsCount: 19), isFalse);
      }
    });

    test('is never triggered within 28 days of the last survey', () {
      for (var i = 0; i < 50; i++) {
        expect(
          isTriggered(
            timeSinceLastSurvey:
                const Duration(days: 28) - const Duration(seconds: 1),
          ),
          isFalse,
        );
      }
    });

    // The final condition is a coin flip, so we only check it can pass.
    test('can be triggered once every condition is met', () {
      final results = {
        for (var i = 0; i < 200; i++)
          isTriggered(timeSinceLastSurvey: const Duration(days: 28)),
      };

      expect(results, contains(true));
    });

    test('can be triggered before any survey was shown', () {
      final results = {for (var i = 0; i < 200; i++) isTriggered()};

      expect(results, contains(true));
    });
  });
}
