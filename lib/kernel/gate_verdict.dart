/// Parsed reply from the config gate.
///
/// Wire format from the backend is `{ ok, url, expires, message }`;
/// the fields are renamed here for clarity but the JSON keys are
/// mapped verbatim so the backend contract stays intact.
class GateVerdict {
  const GateVerdict({
    required this.approved,
    this.link,
    this.note,
    this.ttl,
  });

  /// Backend `ok` — true means show the WebView with [link].
  final bool approved;

  /// Backend `url` — content URL to load.
  final String? link;

  /// Backend `message` — diagnostic note (e.g. "organic").
  final String? note;

  /// Backend `expires` — unix seconds after which [link] must be refreshed.
  final int? ttl;

  factory GateVerdict.fromJson(Map<String, dynamic> map) {
    return GateVerdict(
      approved: map['ok'] as bool? ?? false,
      link: map['url'] as String?,
      note: map['message'] as String?,
      ttl: map['expires'] as int?,
    );
  }

  factory GateVerdict.failure(String note) =>
      GateVerdict(approved: false, note: note);

  bool get hasLink => link != null && link!.isNotEmpty;
}
