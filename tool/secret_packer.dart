// ignore_for_file: avoid_print
// ============================================================
// SECRET PACKER — encodes plaintext secrets into masked byte lists
// ============================================================
// Mirrors lib/mask/veil_cipher.dart exactly. Run with:
//   dart run tool/secret_packer.dart
// Then paste the printed arrays into lib/env/masked_vars.dart.
//
// ⚠️ Always run via `dart run`. PowerShell overflows integers at
//    32 bits on Windows → wrong byte values.
//
// Keep the two constants below IDENTICAL to those in
// lib/mask/veil_cipher.dart (`_seedPhrase`, `_streamLength`).
// ============================================================

const String seedPhrase = 'q7Fn_Bnc9v3rZ!wkr';
const int streamLength = 34;

List<int> buildStream() {
  int hash = 0x811C9DC5;
  for (final int c in seedPhrase.codeUnits) {
    hash = (hash ^ c) & 0xFFFFFFFF;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  int state = hash == 0 ? 0x9E3779B9 : hash;
  final List<int> s = List<int>.filled(streamLength, 0);
  for (int i = 0; i < streamLength; i++) {
    state ^= (state << 13) & 0xFFFFFFFF;
    state ^= state >> 17;
    state ^= (state << 5) & 0xFFFFFFFF;
    state &= 0xFFFFFFFF;
    s[i] = (state >> 16) & 0xFF;
  }
  return s;
}

final List<int> stream = buildStream();

List<int> pack(String plain) {
  final List<int> bytes = plain.codeUnits;
  final List<int> out = List<int>.filled(bytes.length, 0);
  for (int i = 0; i < bytes.length; i++) {
    out[i] = (bytes[i] ^ stream[i % streamLength] ^ (i & 0xFF)) & 0xFF;
  }
  return out;
}

void emit(String label, String plain) {
  if (plain.isEmpty) {
    print('// $label — (empty, populate later)');
    print('const <int>[];\n');
    return;
  }
  final List<int> packed = pack(plain);
  print('// $label  <=  "$plain"');
  print('const <int>[${packed.join(', ')}],\n');
}

void main() {
  // ── Plaintext inputs — edit before running ─────────────────
  // Chip Bounce config endpoint (from the manager).
  const String configEndpoint = 'https://chipbounnce.com/config.php';

  // AppsFlyer GCD base — same across all builds; still encoded so no
  // plaintext appears in the binary.
  const String gcdBase = 'https://gcdsdk.appsflyer.com/install_data/v4.0/';

  // Chrome + WebKit fragments — bump per project.
  const String chromeVersion = '149.0.7783.117';
  const String webkitVersion = '537.36';

  // AppsFlyer Dev Key for Chip Bounce.
  const String attributionKey = 'Ar6YLV8xDNqCB2NknuK9Y3';

  // Firebase project number — matches `project_number` field in
  // `android/app/google-services.json` (project id "chip-bounce").
  const String messagingProject = '88895031752';

  print('=== Chip Bounce secret_packer ===\n');
  emit('cfgEndpointBytes', configEndpoint);
  emit('gcdBaseBytes', gcdBase);
  emit('chromeVersionBytes', chromeVersion);
  emit('webkitVersionBytes', webkitVersion);
  emit('attributionKeyBytes', attributionKey);
  emit('messagingProjectBytes', messagingProject);
}
