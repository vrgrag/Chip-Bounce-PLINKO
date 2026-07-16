import 'masked_vars.dart';
import 'policy_links.dart';

// ============================================================
// CHIP FACADE — single access point for app-wide constants
// ============================================================
// Identity values are plaintext; endpoints / credentials resolve
// lazily through veil_cipher so plaintext never lands in the APK.
//
// Any change to `packageId` must be mirrored in:
//   • android/app/build.gradle.kts (applicationId + namespace)
//   • android/app/src/main/kotlin/**/MainActivity.kt (package …)
//   • android/app/google-services.json (package_name)
//   • android/app/src/main/AndroidManifest.xml (android:label matches
//     `displayName` below)
// ============================================================

class ChipFacade {
  ChipFacade._();

  // ─── Identity ────────────────────────────────────────────
  static const String packageId = 'com.chipbounce.chipbouncegame';
  static const String marketId = 'com.chipbounce.chipbouncegame';
  static const String displayName = 'Chip Bounce';

  // iOS App Store numeric id (unused on Android).
  static const String storeNumericId = '';

  // ─── Resolved endpoints / credentials (masked) ───────────
  static String get gateEndpoint => unlockConfigEndpoint();
  static String get attributionKey => unlockAttributionKey();
  static String get messagingProject => unlockMessagingProject();

  // ─── Public links (plaintext — non-sensitive) ────────────
  static const String privacyUrl = kPrivacyPolicyUrl;
  static const String helpUrl = kSupportUrl;
  static const String homeUrl = kBrandHomeUrl;

  // ─── Timing knobs ────────────────────────────────────────
  // Re-prompt the push invite this many seconds after a Skip (3 days).
  // See android_gray_guide.md §"Push permission" — do not lower.
  static const int pushInviteCooldown = 3 * 24 * 60 * 60;

  // Delay before retrying attribution via GCD when the first
  // callback reports (possibly false) Organic status.
  static const int organicRecheckDelay = 5;
}
