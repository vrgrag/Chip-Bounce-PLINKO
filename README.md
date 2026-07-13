# Chip Bounce

Casual memory puzzle game built in Flutter.

## Gameplay

- A grid of colored neon spheres is briefly revealed. Memorize the positions.
- The board is covered with question marks — reproduce the arrangement by
  picking colors from the palette and tapping the correct cells.
- Correct placements award points; time, streak and perfect-run bonuses stack.
- Every level increases sphere count, color count and reduces the memorize
  window.
- You have 3 lives per run.

## Features

- Portrait-locked gameplay (splash screen supports both orientations).
- Animated neon UI, procedurally rendered spheres and sockets.
- Splash screen driven by real asset warm-up progress (no fake timer).
- Persistent stats: best score, best streak, max level, solved counts.
- Daily quests screen and how-to-play tutorial.
- Privacy Policy and Support pages rendered via `webview_flutter`, both with
  offline-aware error handling and retry.
- Full error handling – all uncaught async errors are captured to avoid crashes.

## Project layout

```
lib/
├── main.dart              # App entrypoint, orientation, error handling
├── theme/app_theme.dart   # Colors & ThemeData
├── models/level_config.dart
├── services/storage_service.dart
├── widgets/               # Reusable neon widgets (buttons, ball, socket, etc.)
└── screens/               # Splash, Home, Game, Daily, HowToPlay, Settings, WebView
```

## Build

```bash
flutter pub get
flutter run                  # debug
flutter build apk --release  # production APK
flutter build appbundle      # Play Store bundle
```

### Adaptive icon

The `Icon.png` asset is pre-installed as both the traditional launcher icon
(`android/app/src/main/res/mipmap-*/ic_launcher.png`) and the adaptive icon's
foreground layer (`ic_launcher_foreground.png` + `mipmap-anydpi-v26/ic_launcher.xml`)
so the foreground fills the entire safe zone with no empty edges. The
background layer uses the deep navy color defined in `res/values/colors.xml`.

If you replace `assets/Icon.png` and want to regenerate the icons, run:

```bash
dart run flutter_launcher_icons
```

## Notes

- The only network permission requested is `INTERNET`, and it is used solely
  by the WebView screens (Privacy Policy / Support). The game itself works
  fully offline.
- If your pub cache lives on a different drive than the project, keep the
  `kotlin.incremental=false` flag in `android/gradle.properties` – it works
  around a known Gradle/Kotlin bug with cross-drive relative paths.
