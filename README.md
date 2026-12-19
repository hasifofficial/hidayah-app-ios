<p align="center">
    <img src="docs/screenshots/app-icon.jpg" width="160" alt="Hidayah app icon">
</p>

<h1 align="center">Hidayah</h1>

<p align="center">
    <em>Your daily ibadah companion for iPhone, iPad and Apple Watch.</em>
</p>

<p align="center">
    <a href="https://apps.apple.com/app/hidayah-app/id1561514506">
        <img src="https://toolbox.marketingtools.apple.com/api/v2/badges/download-on-the-app-store/black/en-us" height="48" alt="Download on the App Store">
    </a>
</p>

This repository contains the source of the
[Hidayah App on the App Store](https://apps.apple.com/app/hidayah-app/id1561514506).
It brings the Quran, prayer times, dhikr and daily habit tracking together in one
free app, with no ads and no subscription.

## Features

- **Quran**: verse-by-verse reading with translations and audio recitation, or
  the page-by-page Madani Mushaf. Bookmarks, notes and continue reading.
- **Prayer Times and Qibla**: times for your location (JAKIM and other
  calculation methods), azan notifications and a Qibla compass, with an AR
  view that lays a prayer mat on your floor facing the Qibla.
- **Dhikr**: Al-Mathurat (Sughra or Kubra) for morning and evening, with an
  English, Malay or Indonesian translation, Hisnul Muslim's du'as for every
  occasion, a Tasbih counter with haptics, and a Rakaat Counter.
- **Istiqamah Tracker**: a daily checklist of good deeds with streaks and levels.
- **Qada Fasting** and **Haid & Nifas**: keep track of fasts to make up and of
  cycles.
- **Widgets**: Prayer Times on the Home and Lock Screen, the Tracker (tick tasks
  straight from the widget) and favourite surahs.
- **Apple Watch**: Prayer Times, Tracker, Tasbih, Rakaat and Qibla on your wrist.
- **Languages**: English, Bahasa Melayu, Chinese (简体中文), Tamil (தமிழ்) and
  Bahasa Indonesia, chosen in Settings or following the device.
- **Your way**: light or dark mode, and text size and translation set for each
  book (Quran, Al-Mathurat, Hisnul Muslim).

## Screenshots

<table>
  <tr>
    <td width="33%"><img src="docs/screenshots/iphone-home.jpg" alt="Home"></td>
    <td width="33%"><img src="docs/screenshots/iphone-quran.jpg" alt="Quran"></td>
    <td width="33%"><img src="docs/screenshots/iphone-prayer.jpg" alt="Prayer Times"></td>
  </tr>
  <tr>
    <td width="33%"><img src="docs/screenshots/iphone-mathurat.jpg" alt="Al-Mathurat"></td>
    <td width="33%"><img src="docs/screenshots/iphone-tracker.jpg" alt="Istiqamah Tracker"></td>
    <td width="33%"><img src="docs/screenshots/iphone-qada.jpg" alt="Qada Fasting"></td>
  </tr>
</table>

## Requirements

- Xcode 26 or newer
- iOS 17.0 or later (the app uses SwiftUI Observation); watchOS 10.0 or later
  for the Watch app
- Swift Package Manager for dependencies

## Getting Started

Clone the repository and open the project in Xcode:

```sh
git clone https://github.com/hasifofficial/hidayah-app-ios.git
cd hidayah-app-ios
open hidayah-app.xcodeproj
```

Packages are resolved automatically. The resolved versions are committed in
`hidayah-app.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`.
The only remote package is Firebase (`FirebaseCore`, `FirebaseCrashlytics`).

Pick the `hidayah-app` scheme and run it on a simulator or device.

## Building and Testing

```sh
# Build the app for the simulator
xcodebuild \
  -project hidayah-app.xcodeproj \
  -scheme hidayah-app \
  -destination 'generic/platform=iOS Simulator' \
  build

# Run the app and widget unit tests (replace the simulator name with one you have)
xcodebuild \
  -project hidayah-app.xcodeproj \
  -scheme hidayah-app \
  -destination 'platform=iOS Simulator,name=<Simulator Name>' \
  test
```

In Xcode, ⌘U on the `hidayah-app` scheme runs both test targets with code
coverage.

## Architecture

The app is organised by feature and uses MVVM for feature screens. Every
dependency is injectable, and the shared instances are only defaults.

- **App**: lifecycle, composition root, navigation and deep links
- **Features**: feature screens, view models and feature components
- **Core**: models, networking, persistence and the tracker domain
- **Shared**: cross-feature UI, form controls, modifiers and services
- **Resources**: assets, fonts, localization and bundled content (Al-Mathurat
  and Hisnul Muslim text, and Mushaf pages)

```mermaid
flowchart LR
    App --> Features --> Core
    App --> Shared
    Features --> Shared
```

`Core` never imports `Features`, and `Shared` never depends on a specific
feature. Alongside the app target there are:

- `hidayah-app-widget/`: the widget extension
- `hidayah-app-watch/` and `hidayah-app-watch-widget/`: the Apple Watch app and
  its complications
- `hidayah-app-tests/` and `hidayah-app-widget-tests/`: unit tests that mirror
  the source folders

See [ARCHITECTURE.md](ARCHITECTURE.md) for the full picture: persistence, Watch
sync, prayer time calculation, concurrency, localization and test conventions.

## Contributions

Issues and pull requests are welcome. Before opening a pull request, read
[ARCHITECTURE.md](ARCHITECTURE.md), follow its test conventions
(`test_<subject>_should_<expectation>()` with Arrange/Act/Assert sections) and
make sure the test suite passes.
