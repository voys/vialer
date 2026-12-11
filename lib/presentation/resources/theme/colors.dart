// Never import anything from Flutter here!

import 'package:json_annotation/json_annotation.dart';

import '../../../data/models/user/brand.dart';

part 'colors.g.dart';

// Why ints?
//
// The reason a type of int is used for all values instead of
// Color, is because dart:ui (where Color comes from) is not available
// on non-Flutter Dart. This means that when running a script locally
// or on CI that wants to use these values, fails.
//
// Specifically a script for generating native values uses these.
//
// Another small bonus is that writing color definitions is shorter since you
// don't have to call the Color constructor everytime!
@JsonSerializable(createFactory: false)
class Colors {
  const Colors({
    required this.primary,
    required this.primaryDark,
    required this.primaryLight,
    required this.primaryLighter,
    required this.splashScreen,
    required this.primaryGradientStart,
    required this.primaryGradientEnd,
    this.infoText = 0xFF666666,
    this.disabledText = 0xFFA3A3A3,
    this.onPrimary = 0xFFFFFFFF,
    this.grey1 = 0xFFCCCCCC,
    this.grey2 = 0xFFD8D8D8,
    this.grey3 = 0xFFE0E0E0,
    this.grey4 = 0xFF8F8F8F,
    this.grey5 = 0xFF8B95A3,
    this.grey6 = 0xFF666666,
    this.grey7 = 0xFFF6F6F6,
    this.settingsBackgroundHighlight = 0xFFEFF0F8,
    this.green1 = 0xFF28CA42,
    this.green2 = 0xFFACF5A6,
    this.green3 = 0xFF046614,
    this.red1 = 0xFFDA534F,
    this.answeredElsewhere = 0xFF1F86FF,
    this.notAvailable = 0xFF840D09,
    this.notAvailableAccent = 0xFFFFBABF,
    this.availableElsewhere = 0xFF0047CE,
    this.availableElsewhereAccent = 0xFFECEEF7,
    this.dnd = 0xFFD1530B,
    this.dndAccent = 0xFFFFC999,
    this.available = 0xFF075B15,
    this.availableAccent = 0xFFA2F39C,
    int? onPrimaryGradient,
    this.errorBorder = 0x57DA534F,
    this.errorContent = 0xFFDA534F,
    this.errorBackground = 0x4D000000,
    int? textButtonForeground,
    int? buttonBackground,
    int? buttonShade,
    this.raisedColoredButtonText = 0xFFFFFFFF,
    this.appBarForeground = 0xFFFFFFFF,
    int? appBarBackground,
    int? notificationBackground,
    int? onboardingShape,
    int? onboardingAccentShape,
    this.userAvailabilityAvailable = 0xFFACF5A6,
    this.userAvailabilityAvailableAccent = 0xFF046614,
    this.userAvailabilityAvailableAvatar = 0xFF63E06F,
    this.userAvailabilityBusy = 0xFFFFADAD,
    this.userAvailabilityBusyAccent = 0xFF8F0A06,
    this.userAvailabilityBusyAvatar = 0xFFFFA257,
    this.userAvailabilityUnavailable = 0xFFFFD0A3,
    this.userAvailabilityUnavailableAccent = 0xFFD45400,
    this.userAvailabilityUnavailableIcon = 0xFFFF7B24,
    this.userAvailabilityUnknown = 0xFFF5F5F5,
    this.userAvailabilityUnknownAccent = 0xFF666666,
    this.userAvailabilityOffline = 0xFF2A3041,
    this.userAvailabilityOfflineAccent = 0xFFFFFFFF,
    this.availabilityHeader = 0xFF2A3041,
    this.settingsBadge = 0xFFF15A29,
    this.background = 0xFFFFFFFF,
    this.surface = 0xFFFFFFFF,
    this.textPrimary = 0xFF2A3041,
  }) : onPrimaryGradient = onPrimaryGradient ?? onPrimary,
       textButtonForeground = textButtonForeground ?? primary,
       buttonBackground = buttonBackground ?? primaryLight,
       buttonShade = buttonShade ?? primary,
       appBarBackground = appBarBackground ?? primary,
       notificationBackground = notificationBackground ?? primary,
       onboardingShape = onboardingShape ?? primaryLight,
       onboardingAccentShape = onboardingAccentShape ?? primary;

  /// The dark mode counterpart of the default constructor.
  ///
  /// Every value is picked to meet WCAG AA contrast (4.5:1 for text) on
  /// [background]. Light tints become dark tints and the other way around,
  /// so [primaryDark] is a light color here: it's the strong text color on
  /// [primaryLight] surfaces. Content on [primary] uses [onPrimary], which is
  /// dark because [primary] is a light tone in dark mode.
  const Colors.dark({
    required this.primary,
    required this.primaryDark,
    required this.primaryLight,
    required this.primaryLighter,
    required this.splashScreen,
    required this.primaryGradientStart,
    required this.primaryGradientEnd,
    required this.onPrimary,
    this.infoText = 0xFFA8A8AD,
    this.disabledText = 0xFF838388,
    this.grey1 = 0xFF7C7C81,
    this.grey2 = 0xFF4A4A4F,
    this.grey3 = 0xFF38383C,
    this.grey4 = 0xFF949499,
    this.grey5 = 0xFFA0A9B6,
    this.grey6 = 0xFFA8A8AD,
    this.grey7 = 0xFF2A2A2D,
    this.settingsBackgroundHighlight = 0xFF2C2D38,
    this.green1 = 0xFF28CA42,
    this.green2 = 0xFF1C4422,
    this.green3 = 0xFF8EE59A,
    this.red1 = 0xFFDA534F,
    this.answeredElsewhere = 0xFF5AA2FF,
    this.notAvailable = 0xFFFFA9A6,
    this.notAvailableAccent = 0xFF4F1E1E,
    this.availableElsewhere = 0xFF8AB4FF,
    this.availableElsewhereAccent = 0xFF1E2A44,
    this.dnd = 0xFFFFB57D,
    this.dndAccent = 0xFF4D2E14,
    this.available = 0xFF8EE59A,
    this.availableAccent = 0xFF1C4422,
    // Gradients keep their light colors, so the content on them stays white.
    this.onPrimaryGradient = 0xFFFFFFFF,
    this.errorBorder = 0x80FF6B66,
    this.errorContent = 0xFFFF6B66,
    this.errorBackground = 0x4D000000,
    int? textButtonForeground,
    int? buttonBackground,
    int? buttonShade,
    int? raisedColoredButtonText,
    int? appBarForeground,
    int? appBarBackground,
    int? notificationBackground,
    int? onboardingShape,
    int? onboardingAccentShape,
    this.userAvailabilityAvailable = 0xFF1C4422,
    this.userAvailabilityAvailableAccent = 0xFF8EE59A,
    this.userAvailabilityAvailableAvatar = 0xFF63E06F,
    this.userAvailabilityBusy = 0xFF4F1E1E,
    this.userAvailabilityBusyAccent = 0xFFFFA9A6,
    this.userAvailabilityBusyAvatar = 0xFFFFA257,
    this.userAvailabilityUnavailable = 0xFF4D2E14,
    this.userAvailabilityUnavailableAccent = 0xFFFFB57D,
    this.userAvailabilityUnavailableIcon = 0xFFFF7B24,
    this.userAvailabilityUnknown = 0xFF2C2C2F,
    this.userAvailabilityUnknownAccent = 0xFFB8B8BD,
    this.userAvailabilityOffline = 0xFF3A4258,
    this.userAvailabilityOfflineAccent = 0xFFD6D6DA,
    this.availabilityHeader = 0xFFD6D6DA,
    this.settingsBadge = 0xFFF15A29,
    this.background = 0xFF1C1C1E,
    this.surface = 0xFF2A2A2D,
    this.textPrimary = 0xFFD6D6DA,
  }) : textButtonForeground = textButtonForeground ?? primary,
       buttonBackground = buttonBackground ?? primary,
       buttonShade = buttonShade ?? primary,
       raisedColoredButtonText = raisedColoredButtonText ?? onPrimary,
       appBarForeground = appBarForeground ?? primaryDark,
       appBarBackground = appBarBackground ?? primaryLight,
       notificationBackground = notificationBackground ?? primary,
       onboardingShape = onboardingShape ?? primaryLight,
       // White content sits on this shape, so it keeps the strong light brand
       // color, like the gradients.
       onboardingAccentShape = onboardingAccentShape ?? primaryGradientStart;

  /// Defaults should be left as-is.
  const Colors.vialer({
    int primaryDarkest = 0xFFD45400,
    int primaryDarker = 0xFFE6640E,
    int primary = 0xFFFF7B24,
    int primaryLighter = 0xFFFDBA74,
    int primaryLightest = 0xFFFFEDD5,
  }) : this(
         primary: primary,
         primaryLighter: primaryLighter,
         primaryDark: primaryDarkest,
         primaryLight: primaryLightest,
         splashScreen: primaryLightest,
         primaryGradientStart: 0xFFFF8213,
         primaryGradientEnd: 0xFFE94E1B,
         buttonBackground: primary,
         appBarForeground: primaryDarkest,
         appBarBackground: primaryLightest,
       );

  /// Defaults should be left as-is.
  const Colors.voys({
    int primaryDarkest = 0xFF1E1B4B,
    int primaryDarker = 0xFF000577,
    int primary = 0xFF270597,
    int primaryLighter = 0xFFB7B2F8,
    int primaryLightest = 0xFFF0F0FF,
  }) : this(
         primary: primary,
         primaryLighter: primaryLighter,
         primaryDark: primaryDarkest,
         primaryLight: primaryLightest,
         splashScreen: primary,
         primaryGradientStart: primary,
         primaryGradientEnd: 0xFF7F67D1,
         buttonBackground: primary,
         buttonShade: primaryDarkest,
       );

  /// Defaults should be left as-is.
  const Colors.verbonden({
    int primaryDarkest = 0xFF01243C,
    int primaryDarker = 0xFF1A2D75,
    int primary = 0xFF3336AD,
    int primaryLighter = 0xFF8385D6,
    int primaryLightest = 0xFFD2D3FF,
  }) : this(
         primary: primary,
         primaryLighter: primaryLighter,
         primaryDark: primaryDarkest,
         primaryLight: primaryLightest,
         splashScreen: 0xFFFFFFFF,
         primaryGradientStart: primary,
         primaryGradientEnd: primaryDarkest,
         buttonBackground: primary,
         buttonShade: primaryDarkest,
       );

  /// Defaults should be left as-is.
  const Colors.annabel({
    int primaryDarkest = 0xFF160E2D,
    int primaryDarker = 0xFF382E52,
    int primary = 0xFF645394,
    int primaryLighter = 0xFFABA1C5,
    int primaryLightest = 0xFFEDE9F9,
  }) : this(
         primary: primary,
         primaryLighter: primaryLighter,
         primaryDark: primaryDarkest,
         primaryLight: primaryLightest,
         splashScreen: primaryLightest,
         primaryGradientStart: primary,
         primaryGradientEnd: primaryDarkest,
         buttonBackground: primary,
         buttonShade: primaryDarkest,
       );

  const Colors.vialerDark()
    : this.dark(
        // Less saturated than the brand orange, which glares on dark.
        primary: 0xFFD57A4C,
        onPrimary: 0xFF2B1300,
        primaryDark: 0xFFF0DCC8,
        primaryLight: 0xFF3A2212,
        primaryLighter: 0xFF4A2C17,
        splashScreen: 0xFF3A2212,
        primaryGradientStart: 0xFFFF8213,
        primaryGradientEnd: 0xFFE94E1B,
        // Warm charcoal: dark enough for the titles and text that sit on it.
        onboardingShape: 0xFF2F2621,
        // Toned down from the brand orange, still 4.5:1 for white text.
        onboardingAccentShape: 0xFFB85A30,
      );

  /// Follows the dark tokens of the Voys design system, toned down for less
  /// contrast: neutral surfaces, light purples for text and icons, royal blue
  /// buttons with white text and dark status containers with bright content.
  const Colors.voysDark()
    : this.dark(
        primary: 0xFFA9A4F0,
        onPrimary: 0xFF1D096C,
        primaryDark: 0xFFC8C7F2,
        primaryLight: 0xFF1D096C,
        primaryLighter: 0xFF35139F,
        splashScreen: 0xFF270597,
        primaryGradientStart: 0xFF270597,
        primaryGradientEnd: 0xFF7F67D1,
        buttonBackground: 0xFF3B14B9,
        raisedColoredButtonText: 0xFFFFFFFF,
        background: 0xFF1F1F1F,
        surface: 0xFF2E2E2E,
        textPrimary: 0xFFDEDEDE,
        availabilityHeader: 0xFFDEDEDE,
        infoText: 0xFFADADAD,
        disabledText: 0xFF878787,
        grey1: 0xFF828282,
        grey2: 0xFF474747,
        grey3: 0xFF2E2E2E,
        grey4: 0xFF9A9A9A,
        grey6: 0xFFADADAD,
        grey7: 0xFF2E2E2E,
        settingsBackgroundHighlight: 0xFF1D096C,
        green2: 0xFF192E03,
        green3: 0xFF9AE600,
        answeredElsewhere: 0xFF00BCFF,
        errorContent: 0xFFFF6467,
        userAvailabilityAvailable: 0xFF192E03,
        userAvailabilityAvailableAccent: 0xFF9AE600,
        userAvailabilityBusy: 0xFF460809,
        userAvailabilityBusyAccent: 0xFFFF6467,
        userAvailabilityUnavailable: 0xFF461901,
        userAvailabilityUnavailableAccent: 0xFFFFB900,
        userAvailabilityUnknown: 0xFF2E2E2E,
        userAvailabilityUnknownAccent: 0xFF9A9A9A,
        userAvailabilityOffline: 0xFF626262,
      );

  const Colors.verbondenDark()
    : this.dark(
        primary: 0xFF9396DC,
        onPrimary: 0xFF01243C,
        primaryDark: 0xFFC8C9F0,
        primaryLight: 0xFF1E2150,
        primaryLighter: 0xFF2A2D66,
        splashScreen: 0xFF1C1C1E,
        primaryGradientStart: 0xFF3336AD,
        primaryGradientEnd: 0xFF01243C,
      );

  const Colors.annabelDark()
    : this.dark(
        primary: 0xFFA99CD2,
        onPrimary: 0xFF160E2D,
        primaryDark: 0xFFDDD8EC,
        primaryLight: 0xFF2A2240,
        primaryLighter: 0xFF3A3058,
        splashScreen: 0xFF2A2240,
        primaryGradientStart: 0xFF645394,
        primaryGradientEnd: 0xFF160E2D,
      );

  final int primary;
  final int primaryDark;
  final int primaryLight;
  final int primaryLighter;

  final int infoText;
  final int disabledText;

  /// Color for use when the [primary] color is the background.
  final int onPrimary;

  final int grey1;
  final int grey2;
  final int grey3;
  final int grey4;
  final int grey5;
  final int grey6;
  final int grey7;

  final int settingsBackgroundHighlight;

  final int green1;
  final int green2;
  final int green3;

  final int red1;

  final int answeredElsewhere;

  final int notAvailable;
  final int notAvailableAccent;

  final int availableElsewhere;
  final int availableElsewhereAccent;

  final int dnd;
  final int dndAccent;

  final int available;
  final int availableAccent;

  final int splashScreen;

  final int primaryGradientStart;
  final int primaryGradientEnd;

  final int onPrimaryGradient;

  final int errorBorder;
  final int errorContent;
  final int errorBackground;

  final int textButtonForeground;
  final int buttonBackground;
  final int buttonShade;
  final int raisedColoredButtonText;

  final int appBarForeground;
  final int appBarBackground;

  /// Name should not be changed, this color is expected by
  /// the Android Phone Lib.
  final int notificationBackground;

  /// The softer of the two shapes in the onboarding background.
  final int onboardingShape;

  /// The stronger of the two shapes in the onboarding background, which
  /// white content sits on.
  final int onboardingAccentShape;

  final int userAvailabilityAvailable;
  final int userAvailabilityAvailableAccent;
  final int userAvailabilityAvailableAvatar;
  final int userAvailabilityBusy;
  final int userAvailabilityBusyAccent;
  final int userAvailabilityBusyAvatar;
  final int userAvailabilityUnavailable;
  final int userAvailabilityUnavailableAccent;
  final int userAvailabilityUnavailableIcon;
  final int userAvailabilityUnknown;
  final int userAvailabilityUnknownAccent;
  final int userAvailabilityOffline;
  final int userAvailabilityOfflineAccent;

  final int availabilityHeader;
  final int settingsBadge;

  /// The page background.
  final int background;

  /// Raised content on [background], such as fields, sheets and dialogs.
  final int surface;

  /// The default color for text on [background] and [surface].
  final int textPrimary;

  Map<String, dynamic> toJson() => _$ColorsToJson(this);
}

extension BrandColors on Brand {
  /// The color values associated with this [Brand].
  ///
  /// To use `dart:ui` `Color`s, use `context.colors`, which follows the
  /// current brightness.
  Colors get colors => select(
    vialer: const Colors.vialer(),
    voys: const Colors.voys(),
    verbonden: const Colors.verbonden(),
    annabel: const Colors.annabel(),
  );

  /// The dark mode color values associated with this [Brand].
  Colors get darkColors => select(
    vialer: const Colors.vialerDark(),
    voys: const Colors.voysDark(),
    verbonden: const Colors.verbondenDark(),
    annabel: const Colors.annabelDark(),
  );
}
