import 'dart:typed_data';

// ============================================================
// VEIL CIPHER — per-project keystream string masker
// ============================================================
// Sensitive strings (config endpoint, attribution key, messaging
// id, Chrome/WebKit UA fragments) are stored as encoded byte lists
// in `env/masked_vars.dart`, never as raw literals in the binary.
//
// Scheme (project-unique):
//   1. FNV-1a 32-bit hash over `_seedPhrase` yields a starting state.
//   2. A xorshift32 generator emits `_streamLength` bytes of keystream
//      (high byte of each state).
//   3. Every byte = plain ^ stream[i % len] ^ (i & 0xFF). The
//      positional XOR breaks byte-frequency clustering on repeated
//      plaintext characters.
//
// The transform is symmetric — the same routine encodes (in
// `tool/secret_packer.dart`) and decodes (here).
//
// ─────────────────────────────────────────────────────────────
// [FINGERPRINT] MANDATORY per-project change
// ─────────────────────────────────────────────────────────────
// Both `_seedPhrase` and `_streamLength` MUST differ from every
// prior project. Do not port either value from another repo — the
// on-disk bytes would decode identically and store scanners can
// cluster the family.
//
// If you change either value:
//   1. Re-run `dart run tool/secret_packer.dart` — it reads the same
//      constants from a mirror file so the encoding matches.
//   2. Paste the fresh byte arrays into `lib/env/masked_vars.dart`.
//   3. Delete the old arrays — leaving stale ones in place breaks
//      the runtime decoder silently.
// ============================================================

const String _seedPhrase = 'q7Fn_Bnc9v3rZ!wkr';
const int _streamLength = 34;

Uint8List _buildStream() {
  int hash = 0x811C9DC5;
  for (final int c in _seedPhrase.codeUnits) {
    hash = (hash ^ c) & 0xFFFFFFFF;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }

  int state = hash == 0 ? 0x9E3779B9 : hash;
  final Uint8List stream = Uint8List(_streamLength);
  for (int i = 0; i < _streamLength; i++) {
    state ^= (state << 13) & 0xFFFFFFFF;
    state ^= state >> 17;
    state ^= (state << 5) & 0xFFFFFFFF;
    state &= 0xFFFFFFFF;
    stream[i] = (state >> 16) & 0xFF;
  }
  return stream;
}

final Uint8List _stream = _buildStream();

/// Decodes an encoded byte list back into the original string.
/// Returns "" for empty input — the safe path the app takes until real
/// credentials are packed via `tool/secret_packer.dart`.
String unmask(List<int> packed) {
  if (packed.isEmpty) return '';
  final Uint8List out = Uint8List(packed.length);
  for (int i = 0; i < packed.length; i++) {
    out[i] = (packed[i] ^ _stream[i % _streamLength] ^ (i & 0xFF)) & 0xFF;
  }
  return String.fromCharCodes(out);
}
