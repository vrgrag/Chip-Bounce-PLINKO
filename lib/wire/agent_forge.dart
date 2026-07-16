import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

import '../env/masked_vars.dart';

// ============================================================
// AGENT FORGE — HTTP client wearing a real-device User-Agent
// ============================================================
// Every outgoing request (gate POST, GCD retry, push image fetch)
// AND the WebView share the same UA that mimics Chrome on the real
// Android device. A default Dart / Flutter UA would be a fingerprint.
//
// Chrome + WebKit fragments live behind veil_cipher so no plaintext
// version string ends up in the compiled APK.
//
// GAME THEME CATEGORY: crash (no appid/appname suffix)
// Chip Bounce is a memory-arcade game (recall / pattern mechanics),
// NOT a slot/reel game. The partner backend does NOT expect the
// "appid/<id> appname/<name>" tail. Adding it on a non-slot build
// corrupts the partner's tracking and gets the account flagged.
// ============================================================

class MaskedHttpClient extends http.BaseClient {
  MaskedHttpClient({http.Client? delegate})
      : _delegate = delegate ?? http.Client();

  final http.Client _delegate;
  String _ua = 'Mozilla/5.0';

  String get userAgent => _ua;

  /// Assembles the UA from live device info. Invoke exactly once during
  /// main() BEFORE any bridge starts making requests.
  Future<void> prime() async {
    final String chrome = _pick(unlockChromeVersion(), '128.0.0.0');
    final String webkit = _pick(unlockWebkitVersion(), '537.36');

    try {
      final DeviceInfoPlugin plugin = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final AndroidDeviceInfo a = await plugin.androidInfo;
        final String buildTag = a.display.isNotEmpty ? a.display : a.id;
        final String vendor = a.brand.isNotEmpty ? a.brand : 'google';
        final String model = a.model.isNotEmpty ? a.model : 'Pixel 8';
        _ua = 'Mozilla/5.0 (Linux; Android ${a.version.release}; '
            '$vendor $model Build/$buildTag) '
            'AppleWebKit/$webkit (KHTML, like Gecko) '
            'Chrome/$chrome Mobile Safari/$webkit';
      } else if (Platform.isIOS) {
        final IosDeviceInfo i = await plugin.iosInfo;
        final String os = i.systemVersion.replaceAll('.', '_');
        _ua = 'Mozilla/5.0 (iPhone; CPU iPhone OS $os like Mac OS X) '
            'AppleWebKit/$webkit (KHTML, like Gecko) '
            'Version/${i.systemVersion} Mobile/15E148 Safari/$webkit';
      }
    } catch (_) {
      _ua = 'Mozilla/5.0 (Linux; Android 14; Pixel 8 Build/UP1A.231005.007) '
          'AppleWebKit/$webkit (KHTML, like Gecko) '
          'Chrome/$chrome Mobile Safari/$webkit';
    }
  }

  static String _pick(String value, String fallback) =>
      value.isNotEmpty ? value : fallback;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.putIfAbsent('User-Agent', () => _ua);
    return _delegate.send(request);
  }

  @override
  void close() => _delegate.close();
}

/// Shared HTTP client used by every wire.
final MaskedHttpClient chipHttp = MaskedHttpClient();
