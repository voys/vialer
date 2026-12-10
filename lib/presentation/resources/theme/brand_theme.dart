import 'package:material_ui/material_ui.dart' hide Colors;
import 'package:material_ui/material_ui.dart' as material_colors show Colors;
import 'package:vialer/presentation/resources/theme/colors.dart';

import '../../../data/models/user/brand.dart';
import 'brand_icon_code_points.dart';
import 'colors.vialer.dart';

@immutable
class BrandTheme {
  BrandTheme(this.colors, this.logo, {this.brightness = Brightness.light});

  final FlutterColors colors;
  final IconData logo;
  final Brightness brightness;

  bool get isDark => brightness == Brightness.dark;

  late final splashScreenGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      colors.splashScreen,
      colors.splashScreen,
    ],
  );

  late final primaryGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      colors.primaryGradientStart,
      colors.primaryGradientEnd,
    ],
  );

  late final fieldBorderRadius = BorderRadius.circular(8);

  late final fieldBoxDecoration = BoxDecoration(
    border: Border.all(
      color: colors.grey3,
    ),
    borderRadius: fieldBorderRadius,
  );

  late final navigationBarLabelTextStyle = TextStyle(
    fontSize: 12,
    color: colors.grey6,
  );

  late final navigationBarIconThemeData = IconThemeData(
    size: 18,
    color: colors.grey6,
  );

  late final themeData = ThemeData(
    brightness: brightness,
    colorScheme: isDark ? _darkColorScheme : null,
    scaffoldBackgroundColor: isDark ? colors.background : null,
    canvasColor: isDark ? colors.background : null,
    dividerColor: isDark ? colors.grey3 : null,
    primaryColor: colors.primary,
    primaryColorDark: colors.primaryDark,
    primaryColorLight: colors.primaryLight,
    appBarTheme: AppBarTheme(
      backgroundColor: colors.appBarBackground,
      titleTextStyle: TextStyle(
        color: colors.appBarForeground,
        fontSize: 24,
        fontWeight: FontWeight.bold,
      ),
      iconTheme: IconThemeData(
        color: colors.appBarForeground,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.all(
          colors.textButtonForeground,
        ),
      ),
    ),
    splashColor: material_colors.Colors.transparent,
    navigationBarTheme: NavigationBarThemeData(
      indicatorColor: colors.primary,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? navigationBarIconThemeData.copyWith(
                color: colors.onPrimary,
              )
            : navigationBarIconThemeData,
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? navigationBarLabelTextStyle.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.bold,
              )
            : navigationBarLabelTextStyle,
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.primary,
    ),
    searchBarTheme: SearchBarThemeData(
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 14),
      ),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      elevation: WidgetStateProperty.all(0),
    ),
  );

  // Material widgets we don't style ourselves (dialogs, sheets, menus,
  // pickers) take their colors from here.
  late final _darkColorScheme = ColorScheme.dark(
    primary: colors.primary,
    onPrimary: colors.onPrimary,
    secondary: colors.primary,
    onSecondary: colors.onPrimary,
    error: colors.errorContent,
    surface: colors.background,
    onSurface: colors.textPrimary,
    onSurfaceVariant: colors.grey6,
    surfaceContainerLowest: colors.background,
    surfaceContainerLow: colors.surface,
    surfaceContainer: colors.surface,
    surfaceContainerHigh: colors.surface,
    surfaceContainerHighest: colors.grey3,
    outline: colors.grey2,
    outlineVariant: colors.grey3,
  );
}

extension ThemeOfBrand on Brand {
  // Themes are cached here to prevent constant object creation.
  static BrandTheme? _theme;
  static BrandTheme? _darkTheme;

  /// The light theme. Widgets should use `context.brandTheme` instead, which
  /// follows the current brightness.
  BrandTheme get theme => _theme ??= BrandTheme(FlutterColors(colors), icon);

  BrandTheme get darkTheme => _darkTheme ??= BrandTheme(
    FlutterColors(darkColors),
    icon,
    brightness: Brightness.dark,
  );

  BrandTheme themeFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkTheme : theme;
}

extension BrandIcon on Brand {
  IconData get icon {
    const family = 'BrandIcons';

    // Always use a const constructor for IconData, don't use
    // the `iconCodePoint` extension directly.
    // Otherwise, icons are not tree-shaken.
    return select(
      vialer: const IconData(BrandIconCodePoints.vialer, fontFamily: family),
      voys: const IconData(BrandIconCodePoints.voys, fontFamily: family),
      verbonden: const IconData(
        BrandIconCodePoints.verbonden,
        fontFamily: family,
      ),
      annabel: const IconData(
        BrandIconCodePoints.annabel,
        fontFamily: family,
      ),
    );
  }
}

extension ThemeTargetPlatform on BuildContext {
  bool get isIOS => Theme.of(this).platform == TargetPlatform.iOS;

  bool get isAndroid => Theme.of(this).platform == TargetPlatform.android;
}
