import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../kernel/run_mode.dart';

// ============================================================
// CHIP VAULT — persistence layer (prefs + secure storage)
// ============================================================
// Plain flags live in SharedPreferences; URLs live in encrypted
// secure storage. Keys are deliberately terse / neutral so they do
// not reveal intent in a prefs dump on a rooted device.
// ============================================================

class ChipVault {
  ChipVault({FlutterSecureStorage? secure})
      : _secure = secure ?? const FlutterSecureStorage();

  // Prefs keys — short + generic
  static const String _kRunMode = 'rm_v1';
  static const String _kCachedLink = 'lk_blob';
  static const String _kLinkTtl = 'lk_ttl';
  static const String _kInviteSnooze = 'inv_snz';
  static const String _kPushAccepted = 'psh_ok';
  static const String _kPushOsBlocked = 'psh_os_blk';
  static const String _kPendingLink = 'lk_pnd';

  late final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;

  Future<void> hydrate() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ── Run mode ──
  RunMode readMode() => RunMode.decode(_prefs.getString(_kRunMode));
  Future<void> writeMode(RunMode mode) =>
      _prefs.setString(_kRunMode, mode.encode());

  // ── Cached content link (secure) ──
  Future<String?> readCachedLink() => _secure.read(key: _kCachedLink);
  Future<void> writeCachedLink(String link) =>
      _secure.write(key: _kCachedLink, value: link);

  // ── Link TTL ──
  int? readLinkTtl() => _prefs.getInt(_kLinkTtl);
  Future<void> writeLinkTtl(int unixSeconds) =>
      _prefs.setInt(_kLinkTtl, unixSeconds);
  bool isLinkExpired() {
    final int? ttl = readLinkTtl();
    if (ttl == null) return true;
    return _nowSec() >= ttl;
  }

  // ── Push permission state ──
  bool isPushAccepted() => _prefs.getBool(_kPushAccepted) ?? false;
  Future<void> markPushAccepted(bool value) =>
      _prefs.setBool(_kPushAccepted, value);

  /// True once the user denied the OS dialog — Android will not show it
  /// again, so the invite screen must stop reappearing.
  bool isPushOsBlocked() => _prefs.getBool(_kPushOsBlocked) ?? false;
  Future<void> markPushOsBlocked() =>
      _prefs.setBool(_kPushOsBlocked, true);

  int? readInviteSnooze() => _prefs.getInt(_kInviteSnooze);
  Future<void> writeInviteSnooze(int unixSeconds) =>
      _prefs.setInt(_kInviteSnooze, unixSeconds);

  /// True when the push invite screen should be shown before the WebView.
  bool shouldOfferInvite() {
    if (isPushAccepted()) return false;
    if (isPushOsBlocked()) return false;
    final int? until = readInviteSnooze();
    if (until == null) return true;
    return _nowSec() >= until;
  }

  // ── One-time push link (secure) ──
  Future<void> stashPendingLink(String? link) async {
    if (link == null) {
      await _secure.delete(key: _kPendingLink);
    } else {
      await _secure.write(key: _kPendingLink, value: link);
    }
  }

  Future<String?> takePendingLink() async {
    final String? link = await _secure.read(key: _kPendingLink);
    if (link != null) await _secure.delete(key: _kPendingLink);
    return link;
  }

  static int _nowSec() => DateTime.now().millisecondsSinceEpoch ~/ 1000;
}
