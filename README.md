# Antigravity Glass

A native iOS 26 SwiftUI wrapper for [`https://antigravity.google.com/remote`](https://antigravity.google.com/remote), styled with Apple **Liquid Glass**, dark matte slate surfaces (`#0B0F14`–`#11161D`), subtle Egyptian Blue (`#1034A6`) / Google Blue accents, and an animated GPU-efficient **micro-dot cloud** background.

> **Disclaimer:** Unofficial iOS wrapper. Built & Designed by **Adam Eyd** (`github.com/projectsadameyd`).

---

## Key Features

- **Liquid Glass UI (`iOS 26.0+`):**
  - Uses native `.glassEffect(...)` on iOS 26 with an `.ultraThinMaterial` fallback and crisp `0.75px` translucent white borders (`rgba(255,255,255,0.14)`).
  - Floating bottom capsule navigation bar with spring indicator and haptic feedback (`Home`, `Agents`, `Terminal`, `Customizer`, `Settings`).
  - Compact top-right **Model Selector pill** (`Gemini 2.5 Pro`, `Gemini 2.5 Flash`, `Antigravity Ultra`, `Custom Agent`) backed by `@AppStorage` and a safe JS bridge helper.
- **Animated Micro-Dot Cloud Background (`Canvas` + `TimelineView`):**
  - Multi-layered drifting dot-matrix halftone clouds behind transparent web view surfaces.
  - Switchable pattern styles: **Dot Clouds**, **Subtle Terminal Grid**, and **Pure Matte Black**.
- **Full `WKWebView` Feature Parity:**
  - Persistent `WKWebsiteDataStore.default()` so Google sign-in stays cached across launches.
  - iOS 26 Mobile Safari user agent for Google OAuth, WebRTC, and live previews.
  - Media capture permission delegate (`requestMediaCapturePermissionFor`) for voice dictation and QR pairing.
  - Non-destructive CSS/JS injection (`WKUserScript` at `.atDocumentEnd`) that preserves React state and adds safe bottom padding above the floating bar.
- **Customizer & Settings:**
  - Live customization of Dot Clouds, Dot Opacity, Drift Speed, Pattern Style, Accent Color (Google Blue, Egyptian Blue `#1034A6`, Warm Gold, Minimal White), Typography (SF Pro, SF Pro Rounded, Monospace), and Glass Intensity.
  - Face ID / Passcode App Lock (`LocalAuthentication`), Haptic Feedback toggle, Cache Clear / Session Reload, and About & Credits.

---

## Build `.ipa` Without a Mac (GitHub Actions)

This repository includes [`.github/workflows/build-ipa.yml`](.github/workflows/build-ipa.yml) and [`project.yml`](project.yml) for automated cloud builds:

1. Push this directory to a GitHub repository.
2. Open the **Actions** tab and run **Build Unsigned IPA** (also runs automatically on pushes/PRs to `main`/`master`).
3. When the workflow succeeds, download the **`AntigravityGlass-iOS-IPA`** artifact and unzip it to get **`AntigravityGlass.ipa`**.

### Sideloading (`Sideloadly` / `SideStore`)

- **Sideloadly (Windows / macOS):** Connect your iPhone/iPad, drag `AntigravityGlass.ipa` into Sideloadly, enter your Apple ID, and click **Start**. Trust the developer certificate in *Settings → General → VPN & Device Management*.
- **SideStore (On-Device):** Share `AntigravityGlass.ipa` into SideStore, tap **+**, select the file, and let SideStore sign and install it.

---

## Local Build (macOS + Xcode 26)

```bash
brew install xcodegen
xcodegen generate
open AntigravityGlass.xcodeproj
```

Select a connected iOS 26+ device or simulator and press **Run**.

---

## Credits

- **Antigravity Glass** — Unofficial iOS Wrapper
- **Built & Designed by Adam Eyd** — [`github.com/projectsadameyd`](https://github.com/projectsadameyd)
- **Version:** `1.0.0` (iOS 26 Liquid Glass)
