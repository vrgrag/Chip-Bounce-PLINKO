import '../mask/veil_cipher.dart';

// ============================================================
// MASKED VARS — keystream-encoded endpoints & credentials
// ============================================================
// Every value below is a byte list produced by
// `dart run tool/secret_packer.dart` (which mirrors the veil_cipher
// seed / stream length). Plaintext must NEVER appear here as a
// string literal — that would defeat the whole point of masking.
//
// TEMPLATE / EMPTY-SAFE state:
//   Empty input → veil_cipher.unmask returns "" → the gate call
//   fails gracefully → the app falls back to the native game path.
//
// HOW TO POPULATE / rotate:
//   1. Fill `tool/secret_packer.dart` with the raw endpoint / dev key /
//      messaging id / UA fragments.
//   2. Run:  dart run tool/secret_packer.dart
//   3. Paste the six printed `const <int>[…]` arrays over the ones
//      below (keep names / order identical — the code that consumes
//      them is defined in this file).
//   4. Re-build. Verify the loading screen reaches a verdict from the
//      gate; if the offline screen keeps appearing on a healthy
//      network the arrays are misaligned with the codec seed.
// ============================================================

// [FILLED] Endpoint provided by the manager for Chip Bounce.
const List<int> _cfgEndpointBytes = <int>[
  142, 145, 147, 172, 158, 179, 212, 57, 185, 51, 21, 238, 102, 147, 245, 74,
  45, 242, 3, 252, 17, 12, 194, 129, 55, 150, 58, 193, 16, 170, 248, 79, 129,
  182,
];

// GCD base URL — same across the ecosystem; still encoded per project
// because the codec seed differs.
const List<int> _gcdBaseBytes = <int>[
  142, 145, 147, 172, 158, 179, 212, 57, 189, 56, 24, 237, 96, 151, 174, 69,
  51, 225, 21, 180, 30, 26, 202, 220, 122, 154, 59, 202, 86, 164, 184, 76,
  157, 167, 168, 171, 158, 158, 174, 223, 180, 23, 142, 77, 116, 136, 9,
];

// Chrome major.minor.build.patch for the forged user-agent. Following
// gray_user_agent.mdc: major 149, unique per project.
const List<int> _chromeVersionBytes = <int>[
  215, 209, 222, 242, 221, 167, 204, 33, 226, 104, 82, 175, 53, 203,
];

// WebKit fragment.
const List<int> _webkitVersionBytes = <int>[
  211, 214, 208, 242, 222, 191,
];

// [FILLED] AppsFlyer Dev Key for Chip Bounce.
const List<int> _attributionKeyBytes = <int>[
  167, 151, 209, 133, 161, 223, 195, 110, 158, 21, 13, 221, 70, 206, 206, 79,
  45, 228, 45, 235, 43, 80,
];

// [FILLED] Firebase project number for `chip-bounce` — matches
// `project_number` in android/app/google-services.json.
const List<int> _messagingProjectBytes = <int>[
  222, 221, 223, 229, 216, 185, 200, 39, 237, 110, 78,
];

/// Full POST endpoint that decides web (gray) vs native (game).
String unlockConfigEndpoint() => unmask(_cfgEndpointBytes);

/// AppsFlyer Dev Key (empty until provided).
String unlockAttributionKey() => unmask(_attributionKeyBytes);

/// Firebase project number / sender id (empty until provided).
String unlockMessagingProject() => unmask(_messagingProjectBytes);

/// Chrome major version fragment for the forged user-agent.
String unlockChromeVersion() => unmask(_chromeVersionBytes);

/// WebKit version fragment for the forged user-agent.
String unlockWebkitVersion() => unmask(_webkitVersionBytes);

/// Builds the GCD (Get Conversion Data) retry URL for the given identifiers.
/// Returns "" if the base URL is not decoded — callers must treat "" as
/// "GCD retry unavailable, use whatever attribution the SDK already
/// delivered".
String unlockGcdUrl(String appId, String deviceId) {
  final String base = unmask(_gcdBaseBytes);
  if (base.isEmpty) return '';
  return '$base$appId?devkey=${unlockAttributionKey()}&device_id=$deviceId';
}
