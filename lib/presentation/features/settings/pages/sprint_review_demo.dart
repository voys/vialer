import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/pages/full_screen_page.dart';

class SprintReviewDemoPage extends StatelessWidget {
  const SprintReviewDemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return FullScreenPage(
      title: 'Sprint review demo',
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FaIcon(
                FontAwesomeIcons.mobile,
                size: 64,
                color: theme.primaryColor,
              ),
              const Gap(24),
              Text(
                'Hello, sprint review!',
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const Gap(12),
              Text(
                'This is a brand new screen, added to demo the screenshot '
                'comparison.',
                style: theme.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
