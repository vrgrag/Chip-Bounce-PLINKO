import 'package:clarity_flutter/clarity_flutter.dart';

import '../env/pulse_env.dart';

// ============================================================
// TRAIL — crash-safe facade over Microsoft Clarity
// ============================================================
// Clarity records the NATIVE Flutter surface (loading, invite, native
// game, and the WebView CONTAINER). The DOM inside the WebView is
// invisible to replay — the offer-site funnel (register / login /
// deposit) is only visible via the JS probe wired in WebVeneer.
//
// Every call is guarded — a Clarity failure must NEVER bubble into
// the gray flow. Do not call the Clarity SDK directly, always route
// through this facade. See .cursor/rules/clarity_analytics.mdc.
// ============================================================

class Trail {
  const Trail._();

  static ClarityConfig get config => ClarityConfig(
        projectId: kClarityProjectId,
        // Verbose while wiring a new project; None for release.
        logLevel: LogLevel.None,
      );

  /// Groups the session by AppsFlyer id + attaches attribution tags.
  /// No-op on empty id so a missing af_id never wipes a good user id.
  static void identify(String? aid, {Map<String, String> tags = const {}}) {
    if (kClarityProjectId.isEmpty) return;
    if (aid != null && aid.isNotEmpty) {
      _guard(() => Clarity.setCustomUserId(_clip(aid, 255)));
      tag('aid', aid);
    }
    tags.forEach(tag);
  }

  /// Native screen: sets the label AND emits a stable per-screen event.
  static void screen(String name) {
    screenName(name);
    event('screen_$name');
  }

  static void screenName(String name) {
    if (kClarityProjectId.isEmpty) return;
    _guard(() {
      Clarity.setCurrentScreenName(_clip(name, 255));
      Clarity.setCustomTag('last_screen', _clip(name, 255));
    });
  }

  static void event(String name) {
    if (kClarityProjectId.isEmpty) return;
    _guard(() => Clarity.sendCustomEvent(_clip(name, 254)));
  }

  static void tag(String key, String value) {
    if (kClarityProjectId.isEmpty) return;
    if (value.isEmpty) return;
    _guard(() => Clarity.setCustomTag(key, _clip(value, 255)));
  }

  static String _clip(String v, int max) =>
      v.length <= max ? v : v.substring(0, max);

  static void _guard(void Function() body) {
    try {
      body();
    } catch (_) {}
  }
}
