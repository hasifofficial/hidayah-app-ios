# Haid & Nifas — plan (draft)

Status: phases 1–4 (Core, UI, Nifas, Qada) built on `feature/haid-nifas`, 2026-12-05.
Not yet built: the ghusl and estimate notifications, and a deep link. Illustrations
(drawn in `design/illustrations/gen.py`): `IllustrationHaid` (rose drop, crescent,
teal ghusl badge) for Explore, setup and the status card; `IllustrationNifas` (heart)
inside the nifas ring; `IllustrationGhusl` (teal drops) on the ghusl card;
`IllustrationHaidCalendar` on the estimate card and Calendar row.

## Goal

A standalone feature where a woman logs her haid (period) and nifas
(postpartum bleeding), so that:

- Ramadan fasts missed during haid or nifas can be added to the Qada ledger.
- She gets a reminder to do ghusl (mandi wajib) when either ends.
- She can see her history and is told when a period falls outside her madhab's limits.
- She can see roughly when her next haid is expected, to plan around fasting,
  umrah or travel.

It is an ibadah aid, not a fertility or health app: a simple next-period
estimate only. No symptoms, no ovulation or fertile windows.

**Out of scope:** the Istiqamah Tracker. Its tasks, streaks, points, widget and
Watch stay exactly as they are.

## Name

Shown as **Haid & Nifas** everywhere in the UI: the Explore card, the screen
title, the Settings toggle ("Haid & Nifas tracking") and the setup sheet. Code
keeps the shorter `Haid` prefix (`HaidManager`, `Features/Haid/`, `haid_` keys,
`isHaidTrackerEnabled`) since it covers both kinds.

## Principles

- **Off by default.** Turned on in Settings; only then does it appear in Explore.
  Users who never turn it on never see it.
- **Discreet.** Not on Home, the widget or the Watch. Notification text never
  says haid or period.
- **On device only.** Stored in the existing SwiftData store. Never sent to
  Crashlytics, logs or any server. No HealthKit in v1.
- **No fatwas.** The app applies the limits of the madhab she picks, flags
  anything outside them, and suggests asking a scholar. It never decides for her.
- **Never silently changes data.** Qada days are only added after she confirms.

## What exists today

| Area | Today | Impact |
|---|---|---|
| Qada | `QadaLedger` per Hijri year; `owedDays` is set by hand; `RamadanCalendar` is Umm al-Qura. | Add days by bumping `owedDays` after she confirms. Umm al-Qura can be a day off Malaysia's dates, so the number must be editable. Auto-adding could double count days she already typed in. |
| Schema | `HidayahSchemaV2` (Qada models). | New model → `HidayahSchemaV3`. The parked fidyah plan also wants V3; whichever lands first takes V3. |
| Explore / flags | Qada Fasting is an Explore feature behind `isQadaFastingEnabled`. | Follow the same pattern. |
| Notifications | `NotificationScheduling` protocol, used by the tracker and prayer schedulers. | Reuse it for the ghusl reminder. |

## Design

### 1. Data (Core)

New files:

- `Core/Models/Haid/HaidPeriod.swift`
  - `HaidPeriod`: `id`, `kind` (`.haid` / `.nifas`), `startDate`, `endDate?`
    (start of day, last day inclusive; nil = ongoing), `qadaResolvedYears` (so
    Qada is never offered twice), `isGhuslAcknowledged`. Dates rather than
    tracker day keys, like the Qada ledger, since the tracker's reset time
    doesn't apply here.
  - `Madhab`: `.shafii`, `.hanafi`, `.maliki`, `.hanbali`.
  - `HaidRules`: per-madhab limits, used only to show notices.

    | | Haid min | Haid max | Nifas max |
    |---|---|---|---|
    | Shafi'i | 1 day | 15 days | 60 days |
    | Hanafi | 3 days | 10 days | 40 days |
    | Maliki | none | 15 days | 60 days |
    | Hanbali | 1 day | 15 days | 40 days |

    Minimum purity between two haid: 15 days (Shafi'i, Hanafi, Maliki), 13
    (Hanbali). Nifas has no minimum. (To be checked against a trusted source /
    a local ustazah before shipping.)
- `Core/Haid/HaidManager.swift` — `@MainActor @Observable` facade like
  `QadaFastingManager`: `start(on:)`, `end(on:)`, `edit`, `delete`,
  `ongoingPeriod`, `history`, `notices(for:)`, `ramadanOverlap(for:)`,
  `nextEstimate`. Takes store, clock and `RamadanCalendar` through `init`.
- `Core/Haid/HaidEstimator.swift` — pure value logic, no storage:
  - Needs at least 2 completed haid periods (3 cycles start-to-start would be
    better; show "Log 2 periods to see an estimate" until then).
  - Cycle length = average of the last 6 start-to-start gaps; period length =
    average of the last 6 lengths. Gaps outside 21–45 days are left out of the
    average (a missed log, nifas, or an unusual month).
  - Shows a window, not a single day: expected start ± 2 days (wider, ± 4, when
    her cycles vary by more than a week).
  - Never earlier than the end of the last period plus her madhab's minimum
    purity (15 days for Shafi'i, Maliki and Hanafi; 13 for Hanbali).
  - Nifas periods and the time after them aren't used.
  - No estimate while a period is ongoing, or when the last one was more than
    3 cycles ago (old data).
  - While a haid is ongoing, `expectedEnd` gives the day it usually ends: the
    first day plus her average length (finished haid since the last nifas,
    capped at the madhab maximum). None for nifas, a first haid, or once that
    day has passed.
- `Core/Persistence/HidayahStore+Haid.swift` — app-only, like `+Qada`.

Schema V3:

- Freeze V2 (nested copies), add `HidayahSchemaV3` with a new
  `StoredHaidPeriod`. No existing model changes.
- Lightweight V2 → V3 stage, plus a migration test like `HidayahStoreMigrationTests`.

Settings (App Group `UserDefaults`): `haidTrackingEnabled`, `haidMadhab`,
`haidGhuslReminder`.

### 2. Screens

- `Features/Haid/` — `HaidView` + `HaidViewModel`, `Components/`.
- Entry point: Explore card, shown only when turned on in Settings (and the
  remote flag allows it). Optional deep link `hidayahapp://inAppDeeplink/haid`.
- Main card: "Start" or "Ongoing · day 4 · End". Start/end default to today,
  with a date picker for logging late.
- History list of past periods (length, Hijri and Gregorian dates), editable and
  deletable.
- **Calendar view** (`Features/Haid/Calendar/`, `HaidCalendarView` +
  `HaidCalendarViewModel`): a month grid, swipe or arrows to change month.
  - Haid days filled, nifas days in a second shade, an ongoing period shown up
    to today. Ramadan days outlined so overlap with Qada is visible.
  - The expected window shown as dotted/hatched days, labelled "Expected" in
    the legend. Never filled like a logged day. During an ongoing haid the
    days from tomorrow to its usual end are dashed instead, and the status
    card reads "Usually ends around …".
  - Each cell shows the Gregorian day with the Hijri day small underneath.
  - Tapping a day opens a sheet: "Start period here", "End period here", or for
    a logged day, edit or delete that period.
  - Below the grid: that month's periods and their lengths.
  - Can reuse layout pieces from `Features/Tracker/Calendar/` but not its data;
    it reads only `HaidManager`.
- Notices (non-blocking), for example: "This is longer than 15 days. In the
  Shafi'i school, bleeding beyond this is istihadah and prayer is required
  again. Please check with a scholar."
- Next-haid card on the main screen when no period is ongoing: "Expected
  around 30 Dec – 3 Jan · in 25 days", plus "Based on your last 4 cycles ·
  usually 28 days". If the window touches Ramadan, add "This may fall in
  Ramadan" (useful for planning Qada).
- Optional reminder 2 days before the window, off by default, neutral wording
  ("A gentle reminder from Hidayah").
- First-time setup sheet: short explanation, madhab choice, privacy note
  ("stays on this iPhone").

### 3. Nifas

In v1, alongside haid. Same rulings for her ibadah (prayer and fasting lifted,
fasts made up, prayers not), but it behaves differently enough to need its own
handling.

- **Starting it.** "Start period" asks Haid or Nifas. Nifas also has its own
  entry, "I've given birth", so it isn't buried. Start date = the day of birth
  (date picker for logging later, since she may log days after).
- **Ongoing card.** "Nifas · day 12 of up to 60" (the madhab maximum), with a
  progress ring instead of the haid day count. Softer, congratulatory first
  line: "Congratulations. May Allah bless your baby."
- **Stopping and restarting.** Bleeding often stops and comes back within the
  nifas time. Ending nifas keeps a "Bleeding came back" button for the rest of
  the madhab maximum, which reopens the same nifas period instead of starting a
  haid. Notice per madhab where a gap of 15+ clean days would make later
  bleeding haid instead (Shafi'i).
- **Notices.** Past the madhab maximum: "Bleeding beyond 60 days is istihadah in
  the Shafi'i school; prayer is required again. Please check with a scholar."
  Miscarriage: shown on the nifas sheet, "If you miscarried, whether this is
  nifas depends on how far along the pregnancy was. Please check with a
  scholar." The app doesn't ask or decide.
- **Calendar.** Nifas days in the second shade (already in the design); the
  remaining days up to the maximum shown as a faint outline while ongoing.
- **Estimate.** Hidden during nifas and until 2 haid periods are logged after
  it (cycles usually change after birth, and breastfeeding can delay them).
  Card reads "Your estimate will come back after 2 periods."
- **Qada.** Nifas often covers a whole Ramadan. The prompt works the same, with
  the count up to 30 days. An ongoing nifas gets the offer once that Ramadan
  is over, without waiting for it to end.
- **Ghusl.** Same reminder when nifas ends (and again if it ends after
  restarting).
- **Data.** Covered by `kind = .nifas` on `HaidPeriod`. "Bleeding came back"
  reopens the same period (`HaidManager.reopenLatest()`), so a stop and restart
  within the maximum stays one continuous period, as the Shafi'i school counts
  the clean days in between. The same works for haid within 15 days.

### 4. Ghusl (mandi wajib)

- When she ends a period: a card on the Haid & Nifas screen, "Remember ghusl (mandi
  wajib) before your next prayer", with a Done button.
- Optional notification if not dismissed, through `NotificationScheduling`.
  Neutral wording: "A gentle reminder from Hidayah".

### 5. Qada integration

- When a period that overlaps Ramadan ends (or when Ramadan ends with a period
  logged inside it), offer: "6 days of Ramadan 1448 were during haid. Add them to
  Qada Fasting?" The number is editable (Umm al-Qura vs local dates, and whether
  the bleeding stopped before Fajr on the last day). Same for nifas: "… were
  during nifas".
- On confirm: `QadaFastingManager.setOwedDays(current + n, for: year)` (already
  clamps to 30), store `qadaDaysAdded` on the period so it's never offered
  twice. Explain that if she already entered these days by hand she should skip.
- Prayers are never added anywhere. Prayers missed during haid or nifas are not
  made up.

### 6. Remote flag

`isHaidTrackerEnabled` in `FeatureFlagKey` / `AppFeature`, so it can be switched
off remotely without losing data, like the other features. Unlike most features it
defaults to on: the Settings switch (off by default) already keeps it hidden, so the
flag only decides whether that switch is offered. `FeatureAvailability.hiddenByUser`
carries her choice alongside the flags.

## Phases

1. **Core** — models, rules, schema V3 + migration test, `HaidManager`, store
   extension, unit tests.
2. **UI** — Settings toggle, setup sheet, Explore card, Haid & Nifas screen, history,
   notices, ghusl card and notification, calendar, estimate, localization
   (`haid_` keys).
3. **Nifas** — start flow, ongoing card, stop and restart, notices, calendar
   shade, estimate pause.
4. **Qada** — Ramadan overlap prompt for haid and nifas.
5. **Later** — Face ID lock on the Haid & Nifas screen, optional HealthKit cycle import,
   istihadah guidance.

## Open questions

1. **Madhab default.** Recommended: Shafi'i (the app is built around Malaysia:
   JAKIM times, Malay Al-Mathurat), chosen in the setup sheet. Separate from the
   Asr setting in Prayer Times.
2. **Fiqh review.** Who checks the limits table and wording before release?

## Tests to add

- `HaidRulesTests`, `HaidManagerTests` (start/end/edit/overlap, ongoing period,
  notices per madhab).
- Nifas: start from birth date, stop and restart within the maximum stays one
  period, restart after the maximum offers haid, notice past the maximum per
  madhab, estimate hidden until 2 haid after nifas, Qada prompt across two
  Ramadans.
- `HidayahStoreMigrationTests`: V2 store opens as V3 with nothing lost.
- `HaidViewModelTests` and a `ViewHost` screen test.
- `HaidCalendarViewModelTests`: days marked per month, periods crossing a month
  boundary, ongoing period, Ramadan outline, start/end from a tapped day.
- Qada prompt: day count across Ramadan start/end, no double offer.
- Feature hidden when the setting or the remote flag is off.
- `HaidEstimatorTests`: too few periods, averaging, outlier gaps left out,
  wider window for irregular cycles, minimum purity floor per madhab, nifas
  ignored, ongoing and stale data.
