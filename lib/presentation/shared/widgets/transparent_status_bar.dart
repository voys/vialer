import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class TransparentStatusBar extends StatelessWidget {
  const TransparentStatusBar({
    required this.child,
    super.key,
    this.brightness,
  });

  final Widget child;

  /// Brightness of the status bar (and other system UI overlay elements).
  ///
  /// Defaults to contrasting with the theme: dark icons on a light theme.
  final Brightness? brightness;

  @override
  Widget build(BuildContext context) {
    final brightness =
        this.brightness ??
        (Theme.of(context).brightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: brightness,
        statusBarBrightness: brightness == Brightness.dark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: child,
    );
  }
}
