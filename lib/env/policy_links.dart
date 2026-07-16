// ============================================================
// POLICY LINKS — public, non-sensitive URLs
// ============================================================
// These strings ship as plaintext in the APK because they surface
// in the native menu (Privacy Policy / Support buttons) and
// obfuscating them would look suspicious to a store reviewer.
//
// Each project owns its OWN URLs — never reuse another project's.
// Play scanners cross-check privacy URLs between listings to
// cluster templated submissions.
// ============================================================

const String kBrandHomeUrl = 'https://chipbounnce.com';
const String kPrivacyPolicyUrl = 'https://chipbounnce.com/privacy-policy.html';
const String kSupportUrl = 'https://chipbounnce.com/support.html';
