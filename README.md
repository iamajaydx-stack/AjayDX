# AjayDX

Fast, lightweight, matte-dark **multi-AI comparison app** built with Flutter (Android) — zero backend, zero paid API keys.

## Tabs (3 Bots + Mix Reply)
1. **Mix Reply** *(default landing screen)* — side-by-side response cards, auto-generated offline **Quick Common Points**, 1-tap **Smart Mix (1 Final Answer)**, Copy Mix, Share Mix, and Refresh.
2. **ChatGPT** — `https://chatgpt.com`
3. **Gemini** — `https://gemini.google.com`
4. **Perplexity** — `https://www.perplexity.ai`

## Key Features
- **Simultaneous Parallel Send** using `Future.wait([...])` with **Auto-Send / Auto-Fill** toggle and **Pending Prompt Queue**.
- **Staggered Fast Boot**: paints Mix Reply on Frame 1; initializes the 3 persistent WebViews staggered at 250ms, 550ms, and 850ms.
- **Smart Throttled Polling**: 900ms extraction poll only after Send/Smart Mix/Refresh; auto-stops on stability (3 unchanged checks) or 45s cap; pauses in background.
- **Voice Typing** (`en_IN` / `hi_IN`), **Local History Drawer** (search, reuse, copy, share, delete, Clear All, legacy-safe decoding), **Live English / Hindi toggle**, and **Settings** sheet.
- **Low-Lag Matte Dark UI** (`#0B0D12` / `#141821` / `#1B202C`) with crisp 1px neon borders and `RepaintBoundary` isolation.

## Cloud Release APK Build (GitHub Actions)
Push to `main` or `master` (or click **Run workflow** in the **Actions** tab). GitHub Actions builds the arm64 release APK and uploads **`AjayDX-APK`**.

*(If you need a universal APK for older 32-bit devices, run `flutter build apk --release` without `--target-platform android-arm64`.)*

Release builds fall back to debug signing when `android/key.properties` is absent (`minSdk 24`, `compileSdk 37`).
