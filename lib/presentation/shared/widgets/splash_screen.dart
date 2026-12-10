import 'package:material_ui/material_ui.dart';

import '../../resources/theme.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({
    this.iconColor = Colors.white,
    this.gradient,
    super.key,
  });

  final Color iconColor;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient ?? context.brandTheme.splashScreenGradient,
      ),
      child: Center(
        child: Icon(
          context.brandTheme.logo,
          size: 64,
          color: iconColor,
        ),
      ),
    );
  }
}
