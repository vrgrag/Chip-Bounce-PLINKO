// ============================================================
// pulse_env.dart — Microsoft Clarity project id (per-project).
// ============================================================
// Never reuse another project's Clarity id — replays would merge
// across apps and poison every funnel view.
//
// The gray-flow shell handles an empty id gracefully: no Clarity
// widget is mounted, and every Trail.* call is a no-op.
//
// Rules from `.cursor/rules/clarity_analytics.mdc`:
//   • All calls go through the `Trail` facade (never call the
//     Clarity SDK directly) — see lib/wire/trail_pulse.dart.
//   • `identify()` is only invoked after `af_id` becomes known
//     (post `AttributionRelay.buildGateBody`).
//   • The injected JS probe stays idempotent via the
//     `window.__chipTrailProbe` guard.
// ============================================================

const String kClarityProjectId = 'xn30p1gm03';
