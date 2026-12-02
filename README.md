# KINETIC

Offline-first, Neo-Brutalist anti-procrastination, mindful friction, and strict phone-locking Android application built with **Flutter & Dart** + native **Android Kotlin**.

## Highlights
- **Zero Preloaded Boilerplate Data:** Starts 100% clean and fresh on first install.
- **Kinetic Launch Animation:** Custom Neo-Brutalist mechanical snap splash sequence on app open.
- **First-Launch Focus Briefing:** 4 swipeable Neo-Brutalist fact cards covering attention residue, short-form dopamine loops, emotional procrastination, and offline defense.
- **Native Android Shield Engine (`AccessibilityService` + `UsageStatsManager` + `BootReceiver`):**
  - 8-second breathing interstitial with intent tags and auto-eject micro-timers.
  - Hard lockdown overlay with Emergency Utility Dock and optional 15-minute cooldown unlock.
  - Surgical YouTube Shorts, Instagram Reels/Explore, and in-app browser blocker.
  - Monotonic kernel clock (`SystemClock.elapsedRealtime()`) + Settings tamper guard.

## Build the APK on GitHub Actions (No PC Required)
1. Unzip `kinetic-android-app.zip`.
2. Create a new GitHub repository and upload the contents of the `kinetic/` folder (make sure `.github/workflows/build-apk.yml` is included).
3. Open the **Actions** tab in your GitHub repository — the **Build KINETIC Android APK** workflow runs automatically on every push to `main`/`master` (or tap **Run workflow** manually).
4. Once green, download the **`kinetic-release-apk`** artifact and install `app-release.apk` on your Android device.

## Android 13–15 Sideloaded Accessibility Note
Android restricts Accessibility Services for sideloaded APKs by default. After installing:
1. Open **Settings → Apps → KINETIC**.
2. Tap the **⋮** menu (top right) → **Allow restricted settings**.
3. Open **KINETIC → Guard → Accessibility Service** and enable **KINETIC Shield Engine**.
