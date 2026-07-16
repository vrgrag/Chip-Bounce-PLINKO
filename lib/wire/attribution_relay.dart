import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';

import '../env/chip_facade.dart';
import '../env/masked_vars.dart';
import 'agent_forge.dart';

// ============================================================
// ATTRIBUTION RELAY — AppsFlyer install attribution + deep links
// ============================================================
// Collects `onInstallConversionData`, `onDeepLinking` and
// `onAppOpenAttribution`, then folds them into the gate request body.
//
// Organic false-positive guard: AppsFlyer sometimes fires
// `af_status == 'Organic'` on the FIRST conversion callback for a
// genuinely paid install. We wait a few seconds then re-query GCD
// to obtain the real attribution before submitting to the gate.
//
// When no dev key is configured yet, the relay short-circuits — the
// install-data future resolves immediately with an empty map so the
// shell does not stall for 30 s before falling back to the game.
// ============================================================

class AttributionRelay {
  AppsflyerSdk? _sdk;

  Map<String, dynamic>? _installData;
  Map<String, dynamic>? _deepLinkData;
  Map<String, dynamic>? _appOpenData;

  final Completer<Map<String, dynamic>> _installReady =
      Completer<Map<String, dynamic>>();
  final Completer<void> _deepLinkReady = Completer<void>();

  bool _launched = false;

  /// Boots the SDK + wires callbacks. Safe to call more than once.
  Future<void> launch() async {
    if (_launched) return;
    _launched = true;

    final String devKey = ChipFacade.attributionKey;
    if (devKey.isEmpty) {
      _completeInstall(<String, dynamic>{});
      _completeDeepLink();
      return;
    }

    final AppsFlyerOptions options = AppsFlyerOptions(
      afDevKey: devKey,
      appId: ChipFacade.storeNumericId,
      showDebug: kDebugMode,
      timeToWaitForATTUserAuthorization: 10,
    );

    final AppsflyerSdk sdk = AppsflyerSdk(options);
    _sdk = sdk;

    sdk.onInstallConversionData((dynamic res) async {
      final Map<String, dynamic> payload = _unpack(res);
      final String? status = payload['af_status']?.toString();
      if (status == 'Organic') {
        await Future<void>.delayed(
          Duration(seconds: ChipFacade.organicRecheckDelay),
        );
        final Map<String, dynamic>? retry = await _gcdRetry();
        _installData = retry ?? payload;
      } else {
        _installData = payload;
      }
      _completeInstall(_installData ?? <String, dynamic>{});
    });

    sdk.onAppOpenAttribution((dynamic res) {
      _appOpenData = _unpack(res);
    });

    sdk.onDeepLinking((DeepLinkResult result) {
      final Map<String, dynamic>? click = result.deepLink?.clickEvent;
      if (click != null) {
        _deepLinkData = Map<String, dynamic>.from(click);
      }
      _completeDeepLink();
    });

    try {
      await sdk.initSdk(
        registerConversionDataCallback: true,
        registerOnAppOpenAttributionCallback: true,
        registerOnDeepLinkingCallback: true,
      );
    } catch (_) {
      _completeInstall(<String, dynamic>{});
      _completeDeepLink();
    }
  }

  Future<Map<String, dynamic>> awaitInstallData({int seconds = 30}) =>
      _installReady.future.timeout(
        Duration(seconds: seconds),
        onTimeout: () => <String, dynamic>{},
      );

  Future<void> awaitDeepLink() => _deepLinkReady.future
      .timeout(const Duration(seconds: 5), onTimeout: () {});

  Future<String?> deviceId() async {
    if (_sdk == null) return null;
    try {
      return await _sdk!.getAppsFlyerUID();
    } catch (_) {
      return null;
    }
  }

  /// Builds the merged gate body according to the Config Request
  /// Contract in android_gray_guide.md §"Config Request Contract".
  Future<Map<String, dynamic>> buildGateBody({
    required String locale,
    String? pushToken,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{};

    // Priority: install > deep link > app-open (first-write-wins).
    if (_installData != null) body.addAll(_installData!);
    _deepLinkData?.forEach(
        (String k, dynamic v) => body.putIfAbsent(k, () => v));
    _appOpenData?.forEach(
        (String k, dynamic v) => body.putIfAbsent(k, () => v));

    // Device-side fields — always overwrite.
    body['af_id'] = await deviceId() ?? '';
    body['bundle_id'] = ChipFacade.packageId;
    body['os'] = Platform.isAndroid ? 'Android' : 'iOS';
    body['store_id'] = ChipFacade.marketId;
    body['locale'] = locale;

    // Push token + Firebase project id are OMITTED (not written as
    // "" / null) when FCM has not yet handed us a token — per the
    // contract, that lets the backend distinguish "no push subsystem"
    // from "empty token".
    if (pushToken != null && pushToken.isNotEmpty) {
      body['push_token'] = pushToken;
    }
    final String project = ChipFacade.messagingProject;
    if (project.isNotEmpty) {
      body['firebase_project_id'] = project;
    }

    if (kDebugMode) {
      debugPrint('[AttributionRelay] gate body: ${jsonEncode(body)}');
    }
    return body;
  }

  Future<Map<String, dynamic>?> _gcdRetry() async {
    try {
      final String? id = await deviceId();
      if (id == null) return null;
      final String appId = Platform.isIOS
          ? ChipFacade.storeNumericId
          : ChipFacade.packageId;
      final String url = unlockGcdUrl(appId, id);
      if (url.isEmpty) return null;

      final dynamic response = await chipHttp.get(
        Uri.parse(url),
        headers: <String, String>{
          'authorization': 'Bearer ${ChipFacade.attributionKey}',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  void _completeInstall(Map<String, dynamic> data) {
    if (!_installReady.isCompleted) _installReady.complete(data);
  }

  void _completeDeepLink() {
    if (!_deepLinkReady.isCompleted) _deepLinkReady.complete();
  }

  static Map<String, dynamic> _unpack(dynamic res) {
    if (res is! Map) return <String, dynamic>{};
    final dynamic inner = res['payload'] ?? res['data'] ?? res;
    if (inner is Map) {
      return inner.map(
        (dynamic k, dynamic v) =>
            MapEntry<String, dynamic>(k.toString(), v),
      );
    }
    return <String, dynamic>{};
  }
}
