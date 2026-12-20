# Cafe Finder

A Material 3 Flutter app for discovering nearby cafés with real-time GPS, Google Maps, Places API (New), Routes API v2, Gemini AI insights, and offline coffee logs.

## Downloads (Android `.apk` & iPhone `.ipa`)

Download the latest compiled app files from **[GitHub Releases](https://github.com/Chaitanyasarkate/cafe-finder-app/releases/latest)**:

- **Android (`.apk`)**: [Download CafeFinder-Android.apk](https://github.com/Chaitanyasarkate/cafe-finder-app/releases/latest/download/CafeFinder-Android.apk)
- **iPhone iOS (`.ipa`)**: [Download CafeFinder-iOS-unsigned.ipa](https://github.com/Chaitanyasarkate/cafe-finder-app/releases/latest/download/CafeFinder-iOS-unsigned.ipa) *(unsigned build — install via AltStore / Sideloadly or re-sign in Xcode)*

> **Note:** Both files are built and attached automatically to the `latest` GitHub Release by [`.github/workflows/ios-build.yml`](.github/workflows/ios-build.yml) on every push to `main`.

## Features

- **Warm Coffee-Shop Theme**: Material 3 Light & Dark themes (espresso brown, warm cream, forest green accents) with matching styled Google Maps.
- **Real-Time GPS & Nearby Search**: `geolocator` permission handling, `25 m` distance-filtered live tracking, radius filters (`1 km`, `2 km`, `5 km`), minimum rating, **Open Now**, and **Work-Friendly** filters.
- **Rich Café Details & Routing**: Photo carousel, top reviews, Walking / Driving / Transit route polylines with distance & ETA, and a **Recenter** button.
- **Gemini AI Assistant**: Natural-language search parsing (e.g., `"quiet wifi open now 5 km"`) and locally cached **"What People Love"** / **"Heads Up"** review summaries.
- **Social & Offline Tools**: **Meet in the Middle** midpoint finder, multi-stop **Coffee Crawl** route builder, shareable links, and offline **My Saved & Coffee Log** with tasting notes.

## Project Structure

```text
lib/
├── main.dart
├── app/                     # App widget & dependency wiring
├── core/
│   ├── config/              # API keys & runtime --dart-define config
│   ├── location/            # GeoPoint & GeolocatorLocationService
│   ├── storage/             # SharedPreferences persistence
│   ├── theme/               # Colors, typography, Light/Dark themes & map styles
│   └── widgets/             # Shimmer & tap-feedback components
└── features/
    ├── ai/                  # Gemini 2.5 Flash summaries & NLP filter parser
    ├── cafes/               # Places/Routes clients, controller, cards, crawl, log
    └── map/                 # CafeMapScreen, Google Map, search bar, bottom sheet
```

## Setup & Verification

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Optional runtime key overrides:

```bash
flutter run \
  --dart-define=GOOGLE_MAPS_API_KEY=your_google_key \
  --dart-define=GEMINI_API_KEY=your_gemini_key
```

---

## Android Build (`.apk`)

Build the release APK locally on Windows, macOS, or Linux:

```bash
flutter build apk --release
```

- **Output file**: `build/app/outputs/flutter-apk/app-release.apk`
- **Install on a connected Android device/emulator**:
  ```bash
  adb install build/app/outputs/flutter-apk/app-release.apk
  ```
- **GitHub Actions artifact**: Every push to `main` also builds and uploads `CafeFinder-Android-release-apk` under the **Actions** tab.

---

## iOS Build for iPhone (`.ipa`)

Apple requires macOS + Xcode to compile iOS apps. You can build either via GitHub Actions (no Mac required) or locally on a Mac:

### Option 1: GitHub Actions (Cloud macOS Build)
1. Push to `main` or trigger **Actions → Build Android (APK) & iPhone (iOS)** in GitHub.
2. Download the **`CafeFinder-iOS-unsigned-ipa`** artifact (`CafeFinder-iOS-unsigned.ipa`).

### Option 2: Build Locally on macOS
- **Unsigned iPhone build (`Runner.app`)**:
  ```bash
  flutter build ios --release --no-codesign
  ```
- **Signed `.ipa` for physical iPhone / TestFlight**:
  1. Open `ios/Runner.xcworkspace` in Xcode and set your **Development Team** under **Signing & Capabilities**.
  2. Run:
     ```bash
     flutter build ipa --release
     ```
  3. **Output file**: `build/ios/ipa/cafe_finder.ipa`
