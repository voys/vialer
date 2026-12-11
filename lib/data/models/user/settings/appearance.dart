/// Whether the app is shown light, dark or the same as the system.
///
/// The names are read by the native Android incoming call screen, so keep
/// them in sync with `FlutterSharedPreferences.kt`.
enum Appearance {
  system,
  light,
  dark;

  static String serializeToJson(Appearance appearance) => appearance.name;

  static Appearance fromJson(dynamic json) =>
      Appearance.values.asNameMap()[json] ?? Appearance.system;
}
