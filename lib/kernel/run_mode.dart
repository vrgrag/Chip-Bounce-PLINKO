/// Which experience the shell locked onto for this install.
///
/// - [web]     → returning user previously routed to the WebView.
/// - [native]  → returning user previously routed to the game.
/// - [pristine] → first launch, verdict not yet committed.
enum RunMode {
  web,
  native,
  pristine;

  static RunMode decode(String? raw) {
    switch (raw) {
      case 'web':
        return RunMode.web;
      case 'native':
        return RunMode.native;
      default:
        return RunMode.pristine;
    }
  }

  String encode() => name;
}
