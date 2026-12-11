import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../../data/models/user/settings/app_setting.dart';
import '../../../../../../data/models/user/settings/appearance.dart';
import '../../../../../../data/models/user/user.dart';
import '../../../../resources/localizations.dart';
import '../../../../shared/widgets/stylized_segmented_control.dart';
import '../../controllers/cubit.dart';
import 'widget.dart';

class AppearanceTile extends StatelessWidget {
  const AppearanceTile(this.user, {super.key});

  final User user;

  @override
  Widget build(BuildContext context) {
    final messages = context.msg.main.settings.list.appearance.theme;

    return SettingTile(
      // The category's title already names it.
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
      mergeSemantics: false,
      child: StylizedSegmentedControl<Appearance>(
        value: user.settings.get(AppSetting.appearance),
        segments: {
          for (final appearance in Appearance.values)
            appearance: switch (appearance) {
              Appearance.system => messages.system,
              Appearance.light => messages.light,
              Appearance.dark => messages.dark,
            },
        },
        // Not through defaultOnSettingChanged, which refuses changes while
        // offline. This setting is local only.
        onChanged: (appearance) => context.read<SettingsCubit>().changeSetting(
          AppSetting.appearance,
          appearance,
        ),
      ),
    );
  }
}
