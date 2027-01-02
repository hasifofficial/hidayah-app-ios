# Hidayah Architecture

## Goals

- Feature-based structure with clear dependency direction.
- MVVM for feature screens.
- Shared services and UI only when genuinely reusable.
- No direct construction of networking or persistence clients inside views.
- Every dependency injectable; shared instances are only defaults.
- User data is never silently lost or replaced.
- Widget support without duplicating app-specific UI code.

## Layers

```
hidayah-app/
  App/          Lifecycle, composition root, navigation, deep links
  Core/         Models, networking, persistence, tracker domain services
  Features/     Feature screens, view models, and feature components
  Shared/       Cross-feature UI, form controls, modifiers, services
  Resources/    Assets, fonts, localization, constants, bundled Al-Mathurat and Hisnul Muslim text and Mushaf pages

hidayah-app-widget/         Widget extension
hidayah-app-watch/          Apple Watch app
hidayah-app-tests/          Unit tests for the app, mirroring hidayah-app/
hidayah-app-widget-tests/   Unit tests for the widget, mirroring hidayah-app-widget/
```

Dependency direction:

```text
App ──► Features ──► Core
 │          │
 └──────────┴────► Shared
```

`Core` must not import `Features`. `Shared` must not depend on a specific feature.

## App

```
App/
  Lifecycle/    AppController, AppDelegate, HidayahApp
  Navigation/   AppRouter, DeeplinkManager, SidebarItem, ListDetailPath
  Root/         RootView, SidebarView, ListDetailView
  Base.lproj/   LaunchScreen.storyboard
```

- `AppController` is the composition root for services and shared state. Its initializer takes the task manager, store, notification scheduler and notification center, defaulting to the shared instances.
- `RootView` owns tab and split-view navigation (see Wide screens).
- `AppRouter` owns tab selection, navigation paths, and sheet state.
- `DeeplinkManager` maps URLs to router destinations. Links use `hidayahapp://inAppDeeplink/` followed by `quran[/<surah>[/<ayah>]]`, `bookmark`, `tracker`, `mathurat[/kubra][/<order>]` (a bare `mathurat/<order>` is a Sughra entry, as links were before Kubra), `hisn[/<chapter>]`, `prayer` (opens Home › Prayer Times), `qibla` (opens Home › Explore › Qibla) or `qada` (opens Home › Explore › Qada Fasting).

### Wide screens

In regular width (iPad, unfolded iPhone Duo) `RootView` shows a split view instead of the tab bar. Layouts follow the width they are given, not the device, so iPad windows of any size work.

- `SidebarView` lists Home, Search and every feature that is on, grouped by `SidebarSection`. Which row is selected is worked out from the navigation paths (`AppRouter.sidebarItem`), never stored, so deep links, Home shortcuts and folding a Duo keep it right. Features still open on a tab's stack (`SidebarItem.tab`), which is what the tab bar shows after folding.
- In windows of 1000pt or more the sidebar stays open. In narrower ones it starts hidden and closes again after a choice. The Mushaf always hides it.
- Home and the tracker switch to two columns when their content has `ContentWidth.minForTwoColumns`. They measure it with `exactContentWidth`, which uses the width the scroll view offers; don't pin content to the container's width, which breaks when the sidebar opens.
- Home's shortcut row grows with its width: up to 6 on a wide screen, where Settings lets the user pick 4 to 6, and 3 on an iPhone in portrait. Until enough are picked for a wide screen, `HomeShortcuts.wideFeatures` fills the rest.
- The Quran, bookmark, note and Hisnul Muslim lists show beside what is open from them in a three-column split view (`ReadingListColumn` and `ReadingDetailColumn`). `ListDetailPath` splits the ordinary navigation path into the two columns and joins it back, so the path is the same as on a phone. In windows under 700pt the page opens over the list instead. Two navigation stacks inside one column don't work: the system merges their bars and pushes.

## Core

```
Core/
  Models/        Mathurat, HisnulMuslim, Quran, Tracker and Widget models
  Networking/    Base, Endpoints, Services
  Persistence/   HidayahStore, Storage
  Tracker/       TaskManager, TrackerHistoryEngine, TrackerNotificationScheduler
  Fasting/       QadaFastingManager, RamadanCalendar
  Haid/          HaidManager, HaidRules, HaidEstimator
  Prayer/        PrayerTimesManager, PrayerTimetableLoader, PrayerNotificationScheduler, PrayerLocator, JakimZone, KemenagCity
  Mathurat/      MathuratLibrary
  HisnulMuslim/  HisnLibrary
  Mushaf/        MushafLibrary, MushafTajweedFonts, MushafRecitation
  Extensions/
```

- `TaskManager` is the tracker domain facade. It takes its store, notification scheduler and clock (`now: () -> Date`) through `init`.
- The user arranges categories in `TrackerArrangeView` (the Rearrange button on the tracker) and tasks by dragging them on their category's card in edit mode (`TrackerTaskDrag` works out the order; it is saved when the finger lifts). The category order is a list of category IDs under `trackerCategoryOrder`; categories not in it, such as a new custom one, come last. A task's order is its `sortOrder`. Anything that lists tasks across categories (widget, Watch, Home) uses `TaskManager.orderedTasks`, which follows both.
- `QadaFastingManager` is the Qada fasting facade: Ramadan days owed per Hijri year (`QadaLedger`) and the makeup fasts kept against them, each counted against the oldest Ramadan still owed. It takes its store, `RamadanCalendar` (Umm al-Qura) and clock through `init`. Its store methods live in `HidayahStore+Qada.swift`, which is app-only.
- `HaidManager` is the Haid & Nifas facade: the periods she logs (`HaidPeriod`, haid or nifas), notices from the madhab limits in `HaidRules`, the next-haid estimate from `HaidEstimator`, the ghusl reminder, and offers to add Ramadan days to the Qada ledger through `QadaFastingManager` (only after she confirms; `HaidViewModel` hides the offers while the config turns Qada Fasting off). It takes its store, `QadaFastingManager`, `RamadanCalendar` and clock through `init`; the madhab is kept under `haidMadhab` (Shafi'i by default). Its store methods live in `HidayahStore+Haid.swift`, which is app-only. Nothing about it is logged or sent anywhere.
- Quran notes (`QuranNote`) are one note per ayah, saved, edited and deleted through `HidayahStore+Quran.swift`, which is app-only; saving blank text deletes the note. A Mushaf page note is written on the page's first ayah (or the ayah it was opened on), like a page bookmark; a long press on an ayah in the Mushaf bookmarks it or writes its note directly, the same records List mode uses. The same file keeps the last-read ayah (`QuranLastRead`) as JSON under `quranLastRead`: the List reader moves it with the ayah at the top of the screen and the Mushaf with the page on screen.
- Hisnul Muslim bookmarks (`HisnBookmark`) are one per du'a, keyed by the du'a id (unique across the book) and keeping the chapter id, toggled through `HidayahStore+Hisn.swift`, which is app-only. They are listed newest first on their own screen (`HisnBookmarkListView`, route `.hisnBookmarks`), opened from the bookmark button in the Hisnul Muslim screen's navigation bar like the Quran's bookmark list, and Home shows up to five of them in their own section after the Quran's ("Saved Ayahs" and "Saved Du'as" when both features are on, a plain "Bookmarks" when only one is; each section is hidden while it has no bookmarks); tapping one opens its chapter scrolled to the du'a (`HisnulMuslimViewModel.focusedDuaID`). A bookmark whose du'a is no longer in the bundled text is kept but not shown. They are separate from Quran bookmarks and not in Search.
- `PrayerTimesManager` is the prayer times facade: settings, the downloaded timetable and what follows from them (see Prayer times).
- `HidayahStore` owns SwiftData persistence, including the schema version and migration plan (see Persistence).
- `Storage` owns App Group `UserDefaults` access and the widget snapshot.
- `TrackerNotificationScheduler` posts tracker reminders through the `NotificationScheduling` protocol, which `UNUserNotificationCenter` conforms to.
- `APIClientService` and `SurahService` are stateless and `Sendable`, and use `async`/`await`. `APIClientService` takes its `URLSession` through `init`.
- `FeatureService` downloads the feature flag file from `hidayah.hasifofficial.com`: `/experiments/staging/config.json` in Debug builds, `/experiments/config.json` in Release (TestFlight and the App Store).
- `SurahCatalog` caches the surah list on disk; its cache location is injectable.
- `BundleMathuratLoader` (behind `MathuratLoading`), `BundleHisnLoader` (behind `HisnLoading`) and `BundleMushafLoader` (behind `MushafLoading`) read the bundled content; their directories are injectable.
- Models are plain value/reference types with no SwiftUI dependencies.

## Features

One folder per feature: `Home`, `Explore`, `Quran`, `Reading`, `Mathurat`, `HisnulMuslim`, `PrayerTimes`, `Tasbih`, `Qibla`, `Rakaat`, `QadaFasting`, `Haid`, `Tracker`, `Search`, `Settings` and `WhatsNew`. Larger features split into sub-folders by screen (for example `Quran/List`, `Quran/Mushaf`, `Tracker/Calendar`), each with its own `Components/` where needed.

### MVVM rules

- **View** — layout, bindings, animations, and navigation callbacks only.
- **ViewModel** — `@Observable` state, derived data, validation, formatting, and feature actions.
- **Shared domain service** — injected into the view model; not created by the view.
- A screen with meaningful state or derived data gets a paired `ViewModel`.
- Feature-only components live in the feature’s `Components/` folder.
- Cross-feature components live in `Shared/UI`.

Examples:

- `TasbihView` owns animation/gesture presentation; `TasbihViewModel` owns counting, phrase state, completion flow, and the free-count vibrate interval.
- `WidgetGuideView` owns presentation; `WidgetGuideViewModel` owns selection and tracker-derived preview data.
- State that must survive tab switches (for example `MathuratViewModel`) is held in `@State` by `RootView`.
- One view model can serve several places through `RootView`. `QadaFastingViewModel` backs the Qada screen, and Home's Qada card reads its `QadaFastingManager`, so logging a fast updates both. Settings' Rakaat focus mode toggle is bound to `RakaatViewModel.usesFocusScreen` itself, so a counter open behind the Settings sheet changes at once.

### Qibla AR

The AR button in the Qibla navigation bar (shown once the compass is `.ready` and the `isQiblaAREnabled` flag is on; off when the config doesn't set it) opens `QiblaARView` as a full-screen cover, handing it the Qibla bearing and distance from `QiblaViewModel`. Everything lives in `Features/Qibla/AR`:

- `QiblaARScene` wraps a RealityKit `ARView`. The session runs `ARWorldTrackingConfiguration` with `.gravityAndHeading`, so world `-z` is true north and the scene is placed straight from the bearing; ARKit reads the compass only when the session starts, which is why the screen has a Recalibrate button that restarts tracking. When the first horizontal plane below the camera is found, the mat is laid 0.9 m ahead along the bearing, with chevrons and a Kaaba marker beyond it; tapping the floor moves the group without turning it. Camera heading reaches SwiftUI only when the rounded degree changes, not every frame.
- `QiblaARGeometry` holds the pure maths (bearing to direction and rotation, heading from the camera transform, alignment hysteresis shared with the compass tolerances) and is unit tested.
- `PrayerMatTexture` draws the mat at runtime with Core Graphics: a colour image plus normal, roughness and metallic maps derived from a height pass of the same drawing, so gold thread shines and the pile stays matte. The head of the image is the mihrab end; the mat mesh is built by hand so that end faces `-z`. The mat also has thickness, a fringe mesh and a soft shadow plane.
- In the simulator, which has no camera, the scene renders with `.nonAR` and a fixed camera so the layout can still be checked.

The AR files are iPhone only and stay out of the Watch target. The camera is used only for the AR view; frames never leave the device, and `NSCameraUsageDescription` is localized in each `InfoPlist.strings`.

## Shared

```
Shared/
  Services/          AppHaptics, Reflection
  UI/
    Background/      App background gradient
    Cards/           Feature cards and icons
    Components/      Settings rows and headers
    Forms/           Form controls, SelectionView, ReadingSettingsView
    Loading/         Loading placeholders
    Modifiers/       View modifiers, such as the load animation
    Reader/          Building blocks shared by the Quran reader, Al-Mathurat and Hisnul Muslim
    Representables/  UIKit wrappers (MailView, SafariView)
```

Naming rule: name components by responsibility, not by the first screen that used them.

## Widget extension

```
hidayah-app-widget/
  AppIntents/      ToggleTaskIntent
  Widgets/
    Tracker/       Tracker widget, provider and view
    QuickSurah/    Quick Surahs widget, configuration intent, provider and view
    Prayer/        Prayer Times widget (Home and Lock Screen), provider and view
  Shared/          WidgetFontLoader
  Resources/       Assets, Fonts.bundle, {en,ms,zh-Hans,ta,id}.lproj/Localizable.strings
  HidayahAppWidgetBundle.swift
  Info.plist
```

- **Tracker widget** reads the lightweight `WidgetContext` snapshot through `Storage`. Tapping a task invokes `ToggleTaskIntent`, which runs on the main actor and updates `TaskManager`.
- The snapshot records its `dayKey` and the task list as it will look after a reset (`resetUpcomingTasks`). Each timeline adds an entry at the next tracker day start, and a snapshot from an earlier day is shown as a fresh day, so the widget rolls over without the app running.
- `ToggleTaskIntent` throws instead of toggling when the store is not persistent, so a tap can never appear to work and then be lost.
- **Quick Surahs widget** uses `AppIntentConfiguration` so users choose surahs in the system's widget configuration UI.
- **Prayer Times widget** reads the `PrayerSchedule` the app saves under `prayerSchedule`. Its timeline has an entry as each time begins and at midnight, so it needs no background work.
- `WidgetFontLoader` registers the widget’s own font bundle at runtime.

## Watch app

```
hidayah-app-watch/
  Sync/        WatchTrackerModel (WatchConnectivity on the Watch)
  Tracker/     Today's tasks
  Tasbih/      Counter with tap and Digital Crown
  Qibla/       Compass
  Prayer/      Prayer times
  Rakaat/      Mirrors the iPhone's live rakaat count and plays its cues
  Resources/   Assets, {en,ms,zh-Hans,ta,id}.lproj (Localizable.strings, InfoPlist.strings)
  HidayahWatchApp.swift
  WatchRootView.swift
  PrivacyInfo.xcprivacy
```

A companion watchOS app (`com.hasifofficial.simple-quran.watchkitapp`) embedded in the iPhone app by the **Embed Watch Content** phase. It needs the iPhone app (`WKRunsIndependentlyOfCompanionApp = NO`) and has five screens: Prayer Times (hidden while the feature is off on the iPhone), Istiqamah tracker, Tasbih, Rakaat and Qibla.

### Tracker sync

The iPhone owns the tracker. The Watch has no store; it shows a snapshot and asks the iPhone for changes over WatchConnectivity.

- **`WatchTrackerSnapshot`** (`Core/Watch/`) — today's day key and tasks, the current streak and level, and when the next tracker day starts and ends, so the Watch can show a fresh day before it hears from the iPhone. Past the end of the following day the Watch is *stale*: it shows the tasks but disables them until the iPhone sends a new snapshot.
- **`WatchTaskCompletion`** — a request to set (not toggle) one task's completion for a given day key, so a request delivered twice changes nothing.
- **`WatchSyncService`** (`Core/Watch/`, iPhone only) — `AppController` starts it with the `TaskManager`. It sets `TaskManager.onTrackerChange`, which runs on every widget refresh, and sends the snapshot with `updateApplicationContext` (plus a live message when the Watch is reachable). Completions from the Watch go through `TaskManager.setTaskCompletion(taskID:isCompleted:dayKey:)`, which ignores another day or a missing task; a request that changes nothing is answered with a fresh snapshot so the Watch drops it. In unit tests the shared instance has no session.
- **`WatchTrackerState`** (`Core/Watch/`) — plain value logic for what the Watch shows: the snapshot with unanswered taps laid on top. Each tap records when it was sent, and each snapshot when it was made (`generatedAt`). A snapshot settles a tap when it already reflects it, was made after the tap was sent (the iPhone has seen it, whether or not it applied it), or has moved past the tap's day, so a tap the iPhone rejected never lingers. It takes `now` as a parameter and is tested in `hidayah-app-tests`.
- **`WatchTrackerModel`** (Watch only) — keeps the `WatchTrackerState` in the Watch's `UserDefaults` so it shows on launch, and asks for a snapshot when the app becomes active. When the iPhone is reachable it sends a tap with `sendMessage` and a reply handler; the iPhone answers with the new snapshot, which settles the tap at once, and any send error falls back to `transferUserInfo`. Otherwise it uses `transferUserInfo` straight away (queued until the iPhone app runs).
- `WatchSyncService` implements both `session(_:didReceiveMessage:)` variants. A message sent without a reply handler only reaches the variant without one, and WatchConnectivity drops it silently when that method is missing.

Adding and editing tasks stays on the iPhone.

### Tasbih and Qibla

Both reuse the iPhone view models: `TasbihViewModel` (tap anywhere or turn the Digital Crown; turning back undoes) and `QiblaViewModel` with `CoreLocationQiblaSensor`. Only the views are Watch-specific. `AppHaptics` plays `WKHapticType`s on watchOS, and `QiblaSensor` leaves out the iOS-only heading orientation and calibration callback. Watches without a compass get the "No Compass" screen.

Free count can buzz each time the count reaches a multiple of a number the user picks (`TasbihViewModel.vibrateInterval`; `nil` is off). That count plays `AppHaptics.success()`, the same buzz as finishing a round, in place of the usual tap. The iPhone saves the number in App Group `UserDefaults` and the Watch in its own, so each device keeps its own choice. The key is spelled out in `TasbihViewModel.vibrateIntervalKey` because the Watch does not build `Storage`; it matches `Storage.StorageKey.tasbihFreeCountVibrateInterval`, and a unit test keeps the two the same. On the Watch, Custom picks from a Crown wheel that steps by ones to 100, tens to 1,000 and hundreds to 10,000.

### Target membership

All five targets use Xcode synchronized folders.

| Target | Folders | Deployment target |
|---|---|---|
| `hidayah-app` | `hidayah-app/` | iOS 17.0 |
| `hidayah-app-widget` | `hidayah-app-widget/` | iOS 18.4 |
| `hidayah-app-tests` | `hidayah-app-tests/` (hosted by the app) | iOS 17.0 |
| `hidayah-app-widget-tests` | `hidayah-app-widget-tests/` and `hidayah-app-widget/` (no host) | iOS 18.4 |
| `hidayah-app-watch` | `hidayah-app-watch/` | watchOS 10.0 |

Targets, folders and schemes share the `hidayah-app` names, and the project is `hidayah-app.xcodeproj`. The app's Swift module is `hidayah_app` (`@testable import hidayah_app`). Bundle IDs, the App Group and notification identifiers keep their original `simple-quran` form, because they identify the app to the App Store and on users' devices.

The widget target keeps its original product and module name, `app-widgetExtension` (`PRODUCT_NAME` and `PRODUCT_MODULE_NAME` are set explicitly). Users' configured Quick Surahs widgets store an App Intent that may be identified by that module, so renaming it could reset their choices. Leave both alone.

Some `Core` files are shared with the widget to support task toggling and snapshot access:

- `Prayer`, `PrayerSchedule` and `PrayerSky`
- Tracker models, `Category`, `TaskDetails`, `SurahBookmark`, `NotificationIdentifier` and `WidgetContext`
- `TaskManager`, `HidayahStore`, and tracker history/notification services
- `Storage` and related identifiers

The shared files are listed in **two** exception sets on the `hidayah-app` folder: one for `hidayah-app-widget` and one for `hidayah-app-widget-tests`, which compiles the same Core files. The two lists must stay identical; a file added to only one breaks the other target's build.

`hidayah-app-watch` has its own exception set on the `hidayah-app` folder listing the files it compiles: `Prayer`, `PrayerSchedule`, `PrayerCountdown`, `PrayerSky`, `WatchPrayerState`, `Category`, `TaskDetails`, `QiblaMath`, `QiblaSensor`, `RakaatCounter`, `RakaatFeedback`, `RakaatLiveState`, `RakaatPrayer`, `WatchTrackerSnapshot`, `WatchTrackerState`, `QiblaViewModel`, `TasbihViewModel`, `AppHaptics`, `Illustration` and `LevelColor`. Anything added to that list must build for watchOS (no UIKit, SwiftData or WidgetKit). `WatchSyncService` is iPhone only and stays out of it.

`hidayah-app-widget-tests` excludes `HidayahAppWidgetBundle.swift` (it has `@main`) and `Info.plist` from the `hidayah-app-widget/` folder.

## Prayer times

`PrayerTimesService` (Aladhan, `api.aladhan.com`), `ESolatService` (JAKIM, `www.e-solat.gov.my`) and `HostedTimetableService` (MUIS and Kemenag, `hidayah.hasifofficial.com`) go through `APIClientService`, like `SurahService`. `PrayerTimetableLoader` picks between them and `PrayerTimesManager` owns the rest:

- **Source.** Three countries get their authority's official times (`PrayerAuthority`), with Automatic or that authority's method chosen: Malaysia from JAKIM's e-Solat for the place's `JakimZone`, Singapore from MUIS's yearly timetable, and Indonesia from Kemenag's timetable for the place's `KemenagCity`. Aladhan fills days the official source is missing and the Hanafi Asr, and stands in when it can't be reached (asked again after an hour, also when few official days are left), with the authority's method (11 for MUIS, 20 for Kemenag). A method chosen outside its country, and everywhere else, is Aladhan. The official sources answer a calendar year at a time, so a run over new year is two requests. e-Solat's month names are Malay.
- **MUIS and Kemenag** have no API, so the app's server keeps their times as static JSON, one file per year: `/prayer/v1/sg/{year}.json`, and `/prayer/v1/id/{year}/{cityId}.json` for each of Kemenag's 517 cities and regencies. They live in the hidayah-app-landing-page repo, made each year by its `scripts/prayer_sg.py` (from MUIS's PDF or data.gov.sg) and `scripts/prayer_id.py` (from Kemenag's SIHAT); its README has the steps. A year that isn't up yet answers 404, which counts as missing days. `v1` is the file format (`HostedTimetableResponse.supportedFormat`); a new format goes in a new folder so older builds keep theirs.
- **Zones and cities.** Neither JAKIM nor Kemenag publishes boundaries, so `JakimZone.nearest` goes by the nearest of a table of towns, and `KemenagCity.nearest` by the nearest city or regency seat. Beside a border that can be the neighbour, a minute or two apart. JAKIM's zones (`JakimZoneList`: names, towns and reassigned codes) come from the server's `/prayer/v1/my/zones.json`, asked for at most every 6 hours in Malaysia, with a bundled copy in `Resources/JakimZones.json`; the later `updatedAt` wins. When JAKIM gives codes to other areas, as in Selangor and Sarawak (SWK08 went from Kuching to Sibu), the list's `version` goes up and its `replacements` move the chosen zone; times saved for a reassigned code are dropped. The landing-page repo's README has the steps. The user can choose the zone or city in Settings (the city list has a search field). With official times the zone's districts or the city show as the location (`PrayerSchedule.locationName`); notifications keep the short place name. The cities are bundled as `Resources/KemenagCities.json`, a copy of the server's `/prayer/v1/id/cities.json`; copy it again when Kemenag adds a regency.
- **Setup.** Until `PrayerSettings.hasCompletedSetup`, the Prayer Times screen presents `PrayerSetupView` as a sheet that can't be swiped away: notifications on or off (asking the system), the azan, the wording, and whether Israk and Dhuha show (and notify). Azan and wording are skipped when notifications are off. Each choice saves as it is made. Settings from 2.0 have no flag, so people who update see the setup once, with their choices already picked, and land on their times; new users go on to choosing a place.
- **Place.** Nothing is located or downloaded until the user taps Use My Location or picks a city. Coordinates are rounded to about a kilometre before they are sent. With an automatic place, each foreground refresh follows the device once it has moved 5 km.
- **Timetable.** 45 days are downloaded at a time and kept as `prayerTimetable`, tagged with the `Basis` (place, method, Asr and high latitude choices) they answer. It downloads again when the basis changes, fewer than 14 days are left or it is a week old. Days whose times don't follow one another, as Aladhan answers near the poles, are dropped.
- **JAKIM from Aladhan** is asked for as a custom method with Fajr at 18°, its angle since 2019; Aladhan's own JAKIM method still uses 20°. Automatic in Malaysia counts as JAKIM.
- **Israk and Dhuha** aren't in Aladhan, and e-Solat and Kemenag have only Dhuha. Otherwise they are 15 and 25 minutes after sunrise (Federal Territories Mufti; JAKIM timetables), can be adjusted, and only notify when turned on.
- **Hidden times.** Sunrise, Israk and Dhuha can be hidden. `PrayerSchedule.hidden` carries that to the Watch; a hidden time doesn't notify but still counts when finding the time of day.
- **Adjustments** are applied on the device, so changing one needs no download.
- **Sharing.** Every change saves the adjusted `PrayerSchedule` for the widget, reschedules the notifications and updates the Watch. The Watch gets nine days as `WatchPrayerState` in the application context.
- **Notifications.** iOS keeps 64 pending notifications; `PrayerNotificationScheduler` uses 54 of them, about ten days of azan (five with early reminders). They are topped up whenever the app opens and by a background refresh (`PrayerBackgroundRefresh`).
- **Wording.** `PrayerMessageTone` words notifications and early reminders. Gentle and Encouraging have a line per prayer, so a new notifying time needs strings for both.
- **Azan.** `Resources/Azan` has the opening of six recordings from [aladhan.com](https://aladhan.com/download-adhans), cut at a pause to fit iOS's 30 seconds. `AzanSound` explains how to add one.
- **Rakaat.** `RakaatViewModel.suggestCurrentPrayer` chooses the latest of the five prayers to have begun (Fajr until Dhuhr), once per prayer; a suggestion isn't remembered as the user's choice.
- **Flag.** `isPrayerTimeEnabled` in the config, off until it says otherwise. Turning it off clears the widget's copy, the notifications and the Watch, and keeps the settings.

## Persistence

- SwiftData store in App Group container: `group.com.hasifofficial.simple-quran`.
- The schema is versioned. `HidayahSchemaV1` is frozen as first built (on development and TestFlight installs; no App Store release has used SwiftData); `HidayahSchemaV2` adds `StoredQadaYear` and `StoredQadaFast` through a lightweight stage and is frozen the same way; `HidayahSchemaV3` adds `StoredHaidPeriod`, also lightweight, and is frozen the same way; `HidayahSchemaV4` adds `StoredQuranNote`, also lightweight, and is frozen the same way; `HidayahSchemaV5` adds `StoredHisnBookmark`, also lightweight. `HidayahStoreMigrationTests` opens V1 to V4 store files and checks nothing is lost. Freeze V5 the same way before changing any model.
- Resetting the tracker leaves the Qada ledger and Haid & Nifas periods alone.
- App Group `UserDefaults` for small preferences and the widget snapshot.
- Widget display data comes from the snapshot; widget task toggles use the shared tracker domain.
- No automatic destructive reset is allowed.
- Clearing tracker data requires an explicit user action.

### Data from 1.x

The App Store app (Simple Quran 1.0–1.2, same bundle ID) kept everything in App Group `UserDefaults`. 2.0 reuses its settings keys (`selectedRecitation`, `selectedTranslation`, `allowKahfReminder`) and imports the rest once, in `HidayahStore+LegacyImport.swift`, when the store opens (so it has run before the widget's task toggle can seed default tasks):

- **Bookmarks** (`bookmarkRecitations`, `[SurahBookmark]` JSON) are added to any 2.0 bookmarks, skipping duplicates and keeping 1.2's newest-first order.
- **Tracker** (`trackerContext`, `TrackerContext` JSON) is imported only into an empty tracker; if 2.0 has saved any task or category, the old key is left alone. Tasks arrive unticked, because 1.2 kept no date for its ticks, and a task in a default category this version no longer has is dropped.
- Each old key is deleted only after its rows save. A failed decode or save leaves the key in place, so the next launch tries again.
- The 1.2 types are frozen as private copies at the bottom of the file; never edit them. Test changes with data in the format from the `1.2` tag (`HidayahStoreLegacyImportTests`).

### Schema versioning

The store opens with the newest schema (`HidayahSchemaV5`) and `HidayahMigrationPlan` (both in `HidayahStore.swift`). Before changing any `@Model`:

1. Freeze the current version by nesting copies of the current models inside it (as `HidayahSchemaV1` to `HidayahSchemaV4` are).
2. Add the next version with the changed models.
3. Add a migration stage to `HidayahMigrationPlan`.

Changing a model without a new version makes the on-disk store fail to open.

### When the store cannot open

`HidayahStore` never replaces user data silently. If the on-disk store fails to open (for example a schema mismatch, or a missing App Group):

- The failure is logged and kept in `loadError`; `isPersistent` is `false`.
- The store runs in memory so the app stays usable, but nothing written survives a relaunch.
- Shared preferences (`trackerActiveDayKey`, `trackerStartDayKey`) and the widget snapshot are left untouched, so the data on disk stays authoritative.
- `AppController` reports the error to Crashlytics and shows the user an alert.
- `TaskManager.loadTasks()` calls `reconnectIfNeeded()`, so a temporary failure recovers on the next load or foreground.

## Bundled content

- `Resources/Mathurat.bundle/sughra.json` and `kubra.json` — Al-Mathurat in its two editions (`MathuratEdition`): the short Sughra (39 entries) and the long Kubra (49). Each entry has its Arabic text, title, repeat count, translation, and whether it is read in the morning, evening or both. A title or translation is either one text per language (`ms`, `en`, `id`) or a single text for every language; a missing translation falls back to the Malay. The reader picks the edition with the book button and the translation with the globe button in the header card, saved as `mathuratEdition` (Sughra until picked) and `mathuratTranslationLanguage` (English until picked). Search follows the same choice. Counter progress is kept in memory per edition and time of day. Morning runs from Fajr until Asr and evening from Asr until the next Fajr, by the prayer timetable while Prayer Times is on (`PrayerTimesManager.activeSchedule`); otherwise evening starts at 15:00 and everything from midnight is morning (`MathuratTime`). Edit the files by hand and run `MathuratLibraryTests`, which guard against accidental edits.
- `Resources/HisnulMuslim.bundle/hisn.json` — Hisnul Muslim (Sa'id Al-Qahtani): 132 chapters and 267 du'as, each with its Arabic, an English, Malay and Indonesian translation and the narration reference in each language. It shows one translation: the language the reader picks with the globe button in the header card of either Hisnul Muslim screen (like the Quran reader's translation button), saved as `hisnTranslationLanguage`, or until then the language the app's strings are in (`HisnLanguage.app()`), falling back to English. Search follows the same choice. Repeat counts stay in the text as the book gives them, such as "(Three times)"; there is no counter. Du'a ids follow the book's running numbering (1–267). The Arabic is the book's, letter and haraka as printed (transcribed twice independently from the pages and reconciled), except a few misprints that are corrected (a wrong or missing haraka or shadda in 35, 43, 57, 80, 106, 123, 218, 232 and 241, and Abdullah bin 'Amr's name in 226's Malay) and the 33 du'as the book gives only in Malay, which keep their earlier Arabic. Quran passages are in Uthmani script inside ﴿ ﴾, starting and ending where the book's quotation does, each verse ending in its number (drawn in a verse circle, as in Al-Mathurat) (Aal-i-Imraan 190–200 in 4, the three Quls in 70, Ayat al-Kursi in 71, 75 and 100, Al-Baqara 285–286 in 101); outside them numbers use plain digits. The Malay was checked du'a by du'a against the book and corrected (missing or doubled clauses, mistranslations, typos, instructions the book prints around the du'a), the English and Indonesian were then checked against the corrected Arabic, and the Malay writes ﷺ. The references follow the book's footnotes: the Malay gives each footnote's citation as printed (one per line, without the virtues or explanations some footnotes add), and the English and Indonesian translate it line for line, with the same sources and numbers. The Search tab matches chapter titles (in the app's language or Arabic) and pushes the chapter on its own stack; the chapter list's own search also looks in the du'a translations. The feature is behind `isHisnulMuslimEnabled`, off unless the config turns it on. `HisnLibraryTests` guard the bundled text like `MathuratLibraryTests`.
- `Resources/Mushaf.bundle/` — `pages.json`, which maps surahs, ayahs, juz and quarter hizb to the 1421 Madani print's pages, and `tajweed-lines.json`, the words on each of every page's lines. `MushafLayoutTests` and `MushafLibraryTests` check the layout against known pages.
- `Resources/MushafTajweed.xcassets/` — the 604 page fonts (each word of a page is one glyph in its font, with tajweed and plain colour palettes), deflated. `scripts/mushaf_tajweed.py` rebuilds these and both JSON files.

## Illustrations

- **In the app.** The 3D-style feature illustrations are in `Assets.xcassets/Illustrations`: one 360×360 PNG per image set, used at every scale, except the Rakaat how-it-works pictures and the Kaaba, which stay SVG so they're sharp at any size. The widget and Watch catalogues hold copies of the ones they use.
- **What's New.** The page art is hosted, not bundled: 960×660 PNGs (3× the 320×220 drawing), light and dark, under `https://hidayah.hasifofficial.com/mobile/assets/whatsnew/` (a folder per release from 2.1, such as `2.1/`). Each page in the `iosWhatsNewPagesConfig` flag points at them with `imageUrl` and `imageUrlDark`; `image` names a bundled asset and is only kept for builds before hosted art. Two images stay in `Assets.xcassets/WhatsNew`: `WhatsNewPerformance`, the page shown when the config has no What's New, and `WhatsNewPlaceholder`, shown while a page's image loads or if it fails.
- **Sources.** The scripts that drew all of these (`gen.py` for the feature illustrations, `gen_whatsnew.py` for What's New, with `render.swift` and `svg2png.swift` to export PNGs) were in `design/illustrations/`, which has been removed. To bring them back, find the commit that removed the folder and restore it from the one before:

  ```bash
  git log --oneline -1 --diff-filter=D -- design/illustrations/gen.py
  git checkout <that commit>^ -- design
  ```

## Localization

The app ships in English (`en`, the development language), Bahasa Melayu (`ms`), Simplified Chinese (`zh-Hans`), Tamil (`ta`) and Bahasa Indonesia (`id`), so Malay, Chinese and Indian Malaysians can each use their own language. It follows the device language unless the reader picks one in Settings › General › Language (`AppLanguage`, `AppLanguageStore`). The picker writes `AppleLanguages` in the app's own defaults, the same value as Settings › Hidayah › Language, so it takes effect at the next launch and the app asks the reader to reopen it. Any other language falls back to English. A new language needs its `.lproj` folders in all four targets, an entry in the project's `knownRegions` and a case in `AppLanguage`, named in its own script.

- App UI: `hidayah-app/Resources/<lang>.lproj/Localizable.strings`
- Widget UI: `hidayah-app-widget/Resources/<lang>.lproj/Localizable.strings`
- Watch UI: `hidayah-app-watch/Resources/<lang>.lproj/Localizable.strings`. It repeats the keys the shared view models and default category names use (`tasbih_`, `qibla_`, `default_category_`; the iPhone-only `qibla_ar_` keys are not repeated); keep their text the same as the app's, except where the Watch deliberately uses shorter wording (`tasbih_vibrate_every_format`, `rakaat_header_title`, `rakaat_tashahhud_prompt`).
- Watch widget UI: `hidayah-app-watch-widget/Resources/<lang>.lproj/Localizable.strings`
- Permission prompts: `InfoPlist.strings` in `hidayah-app/Resources/<lang>.lproj` (from `Info.plist`) and `hidayah-app-watch/Resources/<lang>.lproj` (the Watch sets its prompt in build settings).
- Every key added to an `en.lproj` file must also be added to the matching `ms.lproj`, `zh-Hans.lproj`, `ta.lproj` and `id.lproj` file, with the same format specifiers (positional `%1$d` where the order changes). Keep Malay to Malaysian usage (Subuh, Zohor, Isyak, solat, Kiblat) and Indonesian to Indonesian usage (Zuhur, Magrib, Isya, salat, Kakbah).
- Chinese and Tamil follow the words Malaysian Chinese and Tamil Muslims use. Chinese: 真主, 古兰经, 章 (surah), 节 (ayah), 礼拜, 晨礼, 晌礼, 晡礼, 昏礼, 宵礼, 朝向 (Qibla), 祈祷词 (du'a), 赞念 (dhikr), 念珠 (tasbih), 斋戒, 斋月, 补斋 (Qada fasting), 拜 (rakaat), with full-width punctuation. Tamil: அல்லாஹ், குர்ஆன், சூரா, வசனம், தொழுகை, சுப்ஹ், லுஹர், அஸர், மஃரிப், இஷா, கிப்லா, துஆ, திக்ர், தஸ்பீஹ், நோன்பு, ரமழான், களா, ரக்அத். Keep Hidayah, Al-Mathurat, Hisnul Muslim, Istiqamah, surah and reciter names in Latin letters; Tamil joins case endings with a hyphen (`Hidayah-வில்`).
- When text must match the language the strings are shown in, use `Locale.appLanguage` (`Shared/Services/AppLocale.swift`), not `Locale.current` or a fixed `"en"`. Hijri month names and the on-device tracker reflection use it; the reflection is only offered when Apple's model supports that language.
- Website links go through `Constants.websiteUrl(path:)`, which opens the `/ms/`, `/zh/`, `/ta/` or `/id/` page for those languages (the website's Chinese folder is `zh`, not `zh-Hans`). Those pages live in the landing-page repo; a language's pages must be live before an app build that links to them ships.
- Never rely on the app’s localization bundle from inside the widget or the Watch app; each target has its own bundle.
- Use feature-prefixed keys (`setting_`, `tracker_`, `tasbih_`, `mathurat_`, `hisn_`, `widget_`, `watch_`).
- Arabic Quran/dhikr content, user-created names, and numeric values are data, not UI chrome.
- Localize default category names when they are shown, not when they are saved. Day records keep the category name as it was saved (a record saved from the widget holds the raw key), so look default names up from the category ID.
- Known gap: the default tracker tasks (`TaskManager.loadDefaultTasks`) are saved as English names, so they stay English in every language. Text from the Quran API (surah meanings, translations) is also not localized by the app. Hisnul Muslim's du'as have English, Malay and Indonesian translations only, so Chinese and Tamil show English.

## Concurrency

The project builds in Swift 5 mode with `SWIFT_STRICT_CONCURRENCY = complete` and `SWIFT_UPCOMING_FEATURE_INFER_SENDABLE_FROM_CAPTURES`. Production code has no concurrency warnings; keep it that way.

- UI state, the tracker domain and persistence are `@MainActor`: `TaskManager`, `HidayahStore`, `TrackerNotificationScheduler`, `SurahCatalog`, `AppController`, `AppRouter`, `DeeplinkManager` and every `@Observable` view model.
- Content loaders and networking services are `Sendable`; requests, JSON decoding and image decoding run off the main actor.
- Callbacks the system delivers on the main queue (`NotificationCenter` observers with `queue: .main`) use `MainActor.assumeIsolated`.
- `nonisolated(unsafe)` is allowed only with a comment explaining why it is safe.

## Dependency injection and testing

Shared instances (`TaskManager.shared`, `HidayahStore.shared`, `SurahCatalog.shared`, `TrackerNotificationScheduler.shared`) are defaults for production wiring only. New types take their dependencies through `init`, defaulting to the shared instance.

When the process hosts unit tests, `AppEnvironment.isRunningUnitTests` switches the shared instances to an in-memory store, a separate preferences suite and a separate catalog cache, so tests never touch real data.

### Test targets

- **`hidayah-app-tests`** — hosted by the app. Covers Core, navigation, view models and every screen. Screens are rendered with `ViewHost`, which shows a view in a real window and drives its controls through the accessibility tree.
- **`hidayah-app-widget-tests`** — no host. Compiles the widget sources and the shared Core files directly, so widget code is in the test module without `@testable import`.
- The Watch app has no test target. Its logic lives in shared `Core/Watch` files tested in `hidayah-app-tests/Core/Watch/`; keep Watch-only files to views and WatchConnectivity plumbing.

Both run from the `hidayah-app` scheme (⌘U) with code coverage enabled.

### Test conventions

- Test files mirror the app's folder structure: the tests for `hidayah-app/Core/Tracker/TaskManager.swift` are in `hidayah-app-tests/Core/Tracker/TaskManagerTests.swift`. Shared fakes and fixtures live in each target's `Support/` folder.
- XCTest, with names in the form `test_<subject>_should_<expectation>()`.
- Every test body has `// Arrange`, `// Act` and `// Assert` sections.
- Each test starts clean: a fresh in-memory store, `resetStorage()`, `StubURLProtocol.reset()` and a `TestClock` where dates matter.
- Run the suite on more than one iOS version before merging; some UIKit details (tab bars, SF Symbol accessibility labels) differ between releases.

## Privacy

The app, the widget and the Watch app each ship a `PrivacyInfo.xcprivacy` at the root of their folder. The app and widget declare `UserDefaults` access with reason `1C8F.1` (data shared within the App Group); the Watch app uses its own defaults and declares `CA92.1`. None track or collect data in their own code; Firebase declares its own collection in its SDK manifests.

When code starts using another required-reason API (file timestamps, system boot time, disk space, active keyboards), declare it in every manifest whose target uses it.

## Synchronized folders

- New files inside existing folders are picked up automatically.
- Do not add source references to `project.pbxproj` by hand; doing so causes duplicate-build warnings. Change membership through the synchronized-folder exceptions.
- Moving a shared file that belongs to the widget requires updating both the `hidayah-app-widget` and `hidayah-app-widget-tests` membership exceptions.
- Resource bundles and localized files must remain inside the target that uses them.

## Adding a feature

1. Create `Features/<Feature>`.
2. Add the screen and a paired `@Observable` view model when it has state or derived data.
3. Put feature-only views in `Features/<Feature>/Components`.
4. Put cross-feature UI in `Shared/UI`.
5. Inject services from the composition root or parent screen.
6. Add localization keys under the feature prefix, and translate them in `ms.lproj`, `zh-Hans.lproj`, `ta.lproj` and `id.lproj`.
7. If the feature has a widget, add a dedicated folder under `hidayah-app-widget/Widgets`.
8. If the feature shares a `Core` file with the widget, add it to both widget exception sets. If it comes to the Watch, add the shared files to the `hidayah-app-watch` exception set and the Watch view under `hidayah-app-watch/`.
9. Add tests in the matching folder under `hidayah-app-tests/` (or `hidayah-app-widget-tests/`).
10. If the feature uses a new required-reason API, declare it in the privacy manifests.
11. Build with a clean derived-data path and run the tests before merging.
