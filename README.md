# AjayDX

A fast, lightweight, matte-dark **multi-AI comparison app** built with Flutter (Dart) — zero backend, zero paid API keys, powered by your own logged-in accounts across 6 official AI websites.

## Included AIs
- **ChatGPT** — `https://chatgpt.com`
- **Gemini** — `https://gemini.google.com`
- **Claude** — `https://claude.ai`
- **Perplexity** — `https://www.perplexity.ai`
- **DeepSeek** — `https://chat.deepseek.com`
- **Grok** — `https://grok.com`

## Key Features
- **Lazy-Loaded `IndexedStack`**: Only ChatGPT mounts on cold start; other AIs mount on first tap and stay alive in the background with zero `PageView` gesture conflicts.
- **Single-Box Multi-AI Composer**: Sends once to fill all loaded AIs, queues `pendingPrompt` for unopened tabs, and always copies to clipboard as a backup.
- **Auto-Fill & Optional Auto-Send Mode**: Defaults to safe Auto-Fill mode with a persisted overflow toggle for trying Auto-Send.
- **Voice Typing (`hi_IN` / `en_IN`)**: Matches the instant `HI | EN` language toggle with graceful permission/engine error handling.
- **Local Prompt History Drawer**: Saved via `shared_preferences` with real-time search, tap-to-load, individual delete, and confirmed `Clear All`.
- **Quick Actions**: `Prev AI`, `Next AI`, `Copy Reply` (with paste/edit fallback sheet), `Share`, and `Re-Paste`.
- **Login & Offline Resilience**: Persistent cookies/storage, `Login Help` dialog, `Open in Browser`, `Desktop/Mobile Mode`, `Clear Current Cache`, and matte-dark offline retry card.

## Cloud Release APK Build (GitHub Actions)
Push this repository to GitHub (`main` or `master` branch). GitHub Actions (`.github/workflows/build_apk.yml`) automatically runs `flutter pub get`, `flutter analyze`, and `flutter build apk --release`, then uploads **`AjayDX-APK`** containing `app-release.apk`.

Release builds automatically fall back to debug signing when `android/key.properties` is absent, so the generated APK can be installed directly on Android devices (Android 6.0+ / `minSdk 23`).

## Local Development
```bash
flutter pub get
dart run flutter_launcher_icons
flutter analyze
flutter test
flutter build apk --release
```
