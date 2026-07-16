// ============================================================
// ChipAssets — centralized asset paths for the gray-shell
// ============================================================
// Every gray-shell asset path goes through a constant here. This
// keeps the fingerprint-rename step below to a single-file change.
//
// [FINGERPRINT] The `_pack` segment appears verbatim in the compiled
// APK's asset table. NEVER reuse the same folder name across
// projects — store scanners cluster on identical asset paths.
// If you rename this folder, ALSO update:
//   1. `pubspec.yaml` flutter.assets
//   2. Physically rename the folder on disk
//   3. Re-run `flutter clean` + `flutter pub get`
// ============================================================

class ChipAssets {
  ChipAssets._();

  static const String _pack = 'assets/chip_bounce_shell_pack';

  // Loading (splash / boot router) backgrounds.
  static const String verticalLoading = '$_pack/Vertical_Loading_Screen.webp';
  static const String horizontalLoading = '$_pack/Horizontal_Loading_Screen.webp';

  // No-internet (offline veneer) backgrounds.
  static const String verticalNoWifi = '$_pack/Vertical_Nowifi_Screen.webp';
  static const String horizontalNoWifi = '$_pack/Horizontal_Nowifi_Screen.webp';

  // Notifications invite backgrounds.
  static const String verticalNotifications =
      '$_pack/Vertical_Notifications_Screen.webp';
  static const String horizontalNotifications =
      '$_pack/Horizontal_Notifications_Screen.webp';

  /// Assets that must be warmed before showing the first screen —
  /// currently only the two loading backgrounds, so first-frame Image
  /// decodes do not stall the loading bar animation.
  static const List<String> boot = <String>[
    verticalLoading,
    horizontalLoading,
    verticalNoWifi,
    horizontalNoWifi,
    verticalNotifications,
    horizontalNotifications,
  ];
}
