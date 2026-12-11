import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../resources/localizations.dart';
import 'widget.dart';

class AppearanceCategory extends StatelessWidget {
  const AppearanceCategory({
    required this.children,
    super.key,
  });

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SettingTileCategory(
      icon: FontAwesomeIcons.circleHalfStroke,
      titleText: context.msg.main.settings.list.appearance.title,
      children: children,
    );
  }
}
