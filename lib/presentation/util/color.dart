import 'package:material_ui/material_ui.dart';

import 'package:vialer/presentation/resources/theme.dart';

Color calculateColorForPhoneNumber(BuildContext context, String phoneNumber) {
  // Always the light primary: the dark one is too light to vary into shades
  // that keep white initials readable.
  final hsl = HSLColor.fromColor(context.brand.theme.colors.primary);

  const shadesCount = 6;

  final lightness =
      (hsl.lightness -
              ((phoneNumber.hashCode % shadesCount) - (shadesCount / 2)) * 0.2)
          .clamp(0.2, 0.8);

  return hsl.withLightness(lightness).toColor();
}
