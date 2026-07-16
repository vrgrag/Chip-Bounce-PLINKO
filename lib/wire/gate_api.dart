import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../env/chip_facade.dart';
import '../kernel/gate_verdict.dart';
import 'agent_forge.dart';
import 'chip_vault.dart';

// ============================================================
// GATE API — posts the attribution body, reads the verdict
// ============================================================
// Sends the merged body to the config endpoint. On an approved reply
// the link + ttl are cached so returning launches can fall back to
// them if the network later fails. A missing endpoint or any error
// yields a failure verdict, which routes the user to the native game.
// ============================================================

class GateApi {
  GateApi(this._vault);

  final ChipVault _vault;

  Future<GateVerdict> ask(Map<String, dynamic> body) async {
    final String endpoint = ChipFacade.gateEndpoint;
    if (endpoint.isEmpty) {
      if (kDebugMode) debugPrint('[GateApi] ⛔ endpoint empty — check masked_vars.dart');
      return GateVerdict.failure('no-endpoint');
    }

    if (kDebugMode) {
      debugPrint('[GateApi] → POST $endpoint');
      debugPrint('[GateApi]   body: ${jsonEncode(body)}');
    }

    try {
      final dynamic response = await chipHttp
          .post(
            Uri.parse(endpoint),
            headers: const <String, String>{
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      if (kDebugMode) {
        debugPrint('[GateApi] ← HTTP ${response.statusCode}');
        debugPrint('[GateApi]   body: ${response.body}');
      }

      if (response.statusCode != 200) {
        return GateVerdict.failure('http-${response.statusCode}');
      }

      final Map<String, dynamic> map =
          jsonDecode(response.body) as Map<String, dynamic>;
      final GateVerdict verdict = GateVerdict.fromJson(map);

      if (kDebugMode) {
        debugPrint('[GateApi] verdict: approved=${verdict.approved} '
            'link=${verdict.link} note=${verdict.note}');
      }

      if (verdict.approved && verdict.hasLink) {
        await _vault.writeCachedLink(verdict.link!);
        if (verdict.ttl != null) {
          await _vault.writeLinkTtl(verdict.ttl!);
        }
      }
      return verdict;
    } catch (e) {
      if (kDebugMode) debugPrint('[GateApi] ✗ error: $e');
      return GateVerdict.failure(e.toString());
    }
  }

  Future<String?> cachedLink() => _vault.readCachedLink();
}
