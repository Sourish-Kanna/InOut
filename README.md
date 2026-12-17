# InOut ⏱️

![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)
![Storage](https://img.shields.io/badge/Storage-SQLite%20(Drift)-003B57?logo=sqlite&logoColor=white)
![Backend](https://img.shields.io/badge/Backend-none-lightgrey)

> **A personal office punch in/out tracker: tap to clock in, tap to clock out, and see your hours by day and month.**

InOut is a Flutter app for tracking how long you spend in the office. It records the device time when you clock in and out, adds up your sessions per day, and shows the result in a color-coded calendar with a monthly total. It has no backend and no account.

It is built for one person: tracking my own office hours. **Android is the supported platform (portrait only).** iOS project files exist, but the app has not been built or run on iOS yet.

## Screenshots

<p align="center">
  <img src="doc/images/home.png" alt="InOut Home screen" width="30%">
  <img src="doc/images/calendar.png" alt="InOut Calendar screen" width="30%">
  <img src="doc/images/stats.png" alt="InOut Stats screen" width="30%">
</p>

---

## 📖 Context

> *Office hours add up quietly, and a spreadsheet is too much effort to keep daily.*

I wanted a one-tap way to record in and out times, without maintaining a sheet or trusting my memory at the end of the month. The app is deliberately small: two actions, one calendar, one total.

Design constraints:

- **Personal use only**, so no server, login or sync
- **Device time is trusted**, because this is a self-tracker and not an attendance system
- **Day shifts only**, so a session must start and end on the same day

---

## ✨ Features

### Core Capabilities

- One-tap **Clock In / Clock Out** with the current device time
- **Multiple sessions per day** (lunch breaks, stepping out)
- **Live daily total** with a progress ring toward an editable daily target (default 8 hours)
- **First in, last out and the span between them** for any day
- **Calendar view** (Monday-first) with hours per day and theme-aware color coding
- **Day marks (Leave / Holiday)**: mark dates to adjust required monthly working days without altering logged session hours
- **Monthly total** that follows the visible month
- **Stats tab: required vs. worked hours, current month pace calculation (needed per remaining working day), week and month selectors (up to 6 months / 6 weeks), weekly average, daily average, out time**
- **Out time between sessions**
- **Morning and evening reminders (Mon-Fri)** (reminder times are constants in `lib/utils/reminders.dart` and use IST / Asia/Kolkata)
- **Portrait only** orientation lock
- **Add, edit and delete sessions** manually, with automatic prefill and validation for stale open sessions from earlier days
- **CSV export** straight to `Downloads/InOut/` on Android, including sessions, working day overrides, and day marks
- Light and dark themes
- Editable daily target and partial-threshold settings

### Data / Integrity / UX / Reliability

- An open session survives the app being killed or the phone restarting
- Overlapping sessions, future times, and clock-out before clock-in are rejected
- A session left open from an earlier day is prefilled with clock-in + daily target (capped at 23:59 of that day), and saving requires setting a real clock-out time
- Weekends are never marked as missed, but hours logged on them still count
- Data is stored in a local SQLite database on the device. Use CSV export to keep a copy

### Calendar Colors (Mon-Fri)

| Color | Meaning |
| --- | --- |
| 🟩 Green | At or above the target (default 8h) |
| 🟨 Amber | At or above the partial threshold (default 5h), but under the target |
| 🟥 Red | Under the partial threshold |
| 🩷 Pale red | Past weekday with no hours |
| 🟪 Purple | Day marked as Off (Leave or Holiday with no logged hours) |
| 🟦 Blue | Clocked in right now |

Today is colored by the hours logged so far, and turns blue only while a session is running. The target and partial threshold are editable in **Calendar > Edit targets**. Calendar navigation is Monday-first, limited to the first recorded day and the current month.

### First in / last out

Each day shows three values: the first clock-in, the last clock-out, and the span between them. The span includes breaks, so it is not the same as worked time. While you are still clocked in, "last out" reads *still in* and the span counts up to now.

---

## 🧠 Engineering Highlights

### 1. An open session is just a `NULL` clock-out

The `sessions` table has three columns: `id`, `clock_in`, and a nullable `clock_out`. "Currently clocked in" is simply "a row with no clock-out". There is no separate flag to drift out of sync, and the state survives restarts for free.

### 2. Validation lives in the database layer

Punching, adding and editing all go through the same checks inside a single transaction (overlap, same-day, future times, one open session at a time). The UI can't skip a rule, and a check-then-write can't be interleaved with another write.

### 3. Derived data is never stored

Daily totals, month totals, first-in/last-out, day mark counts, and calendar colors are computed from the database. One ordered Drift stream feeds calendar pages and the selected-day list, so swiping between months does not wait for a new query. Calendar and Stats use the same completed-month total, excluding today.

### 4. Honest handling of forgotten clock-outs

A session left open on a past day is flagged as stale. When editing, Out is prefilled with `clockIn + dailyTarget` capped at 23:59 of that day, preventing invalid cross-day sessions, and saving requires a real clock-out time.

### 5. Ready-made packages, chosen for Flutter 3.50

Flutter 3.50 splits Material into a separate `material_ui` package. `table_calendar` still depends on the old library and failed at runtime, so the calendar uses `flutter_calendar_carousel`, driven through its own theme, style resolver and marker APIs rather than custom cell widgets.

---

## 🧑‍💼 What This Project Demonstrates

- Reactive UI driven by database streams (Drift `watch()` + Riverpod)
- Data integrity rules enforced at the persistence layer
- Designing for real-world mistakes, such as forgotten clock-outs and device clock changes
- Making dependency decisions under a framework migration (the Flutter 3.50 Material split)
- Keeping scope small: no backend, no accounts, no feature creep

---

## 🏗 Tech Stack

### Core

- **Dart / Flutter** 3.50
- **Riverpod** for state management
- **Drift** (SQLite) for local storage

### Packages

- `material_ui`: Material widgets (Flutter 3.50 split)
- `flutter_calendar_carousel`: calendar grid
- `percent_indicator`: daily progress ring
- `flutter_local_notifications`: local notifications
- `csv`, `path_provider`, `intl`: export and formatting
- `flutter_launcher_icons`, `launcher_name`: app icon and name

---

## 🗂 Architecture

``` text
lib/
├── main.dart                  # App + light/dark theme (deepPurple seed, orange accent) + portrait lock
├── data/
│   └── app_database.dart      # Drift tables (Sessions, MonthSettings, AppSettings, DayMarks), queries, validation rules
├── providers/
│   └── providers.dart         # Riverpod stream providers (open session, all sessions, day marks, working days)
├── screens/
│   ├── app_shell.dart         # Bottom navigation
│   ├── home_screen.dart       # Clock button, progress ring, today's sessions, test notification FAB
│   ├── calendar_screen.dart   # Calendar, month total, day marks, day sessions, CSV export
│   └── stats_screen.dart      # Stats tab: required vs worked, current month pace, week/month totals, averages, out time
├── widgets/
│   ├── session_editor.dart    # Add / edit / delete dialog with stale session prefill
│   └── day_summary.dart       # First in / last out / span row
└── utils/
    ├── time_utils.dart        # Durations, daily totals, day status, working days calculation, pace calculation
    ├── csv_export.dart        # CSV builder (sessions, month settings, day marks) and Downloads writer
    ├── reminders.dart         # Morning and evening reminders (Mon-Fri, IST)
    └── app_logger.dart        # Error logger

test/
├── data/
│   ├── app_database_test.dart # Database behavior & DayMarks CRUD
│   └── app_database_migration_test.dart # v2-to-v3 and v3-to-v4 migrations
├── screens/
│   └── calendar_screen_test.dart # Calendar colors and responsive layout
├── theme/
│   └── status_colors_test.dart # Light/dark contrast checks
├── widgets/
│   └── session_editor_test.dart # Stale session prefill & save validation
└── utils/
    └── time_utils_test.dart   # Unit tests covering totals, required days, pace, and session rules
```

### CSV export

Saved to `Downloads/InOut/inout_sessions_<timestamp>.csv`:

```csv
--- SESSIONS ---
ID,Date,Day,Clock In,Clock Out,Minutes,Hours,Status
12,2026-11-18,Wed,09:05,13:00,235,3.92,Completed
13,2026-11-18,Wed,14:00,18:30,270,4.50,Completed
14,2026-11-19,Thu,09:10,,,,Open

--- DAY MARKS ---
Date,Type
2026-11-20,Leave
2026-11-26,Holiday
```

An unfinished session has an empty clock-out and is marked `Open`.

---

## 🚀 Getting Started

### Prerequisites

- Flutter **3.50.0** (pinned in `pubspec.yaml`, Dart `^3.14.0`)
- Android Studio with the Android SDK, and an Android device or emulator
- **Minimum Android version:** 7.0 (API 24)

### Setup

```bash
# Clone
git clone https://github.com/Sourish-Kanna/InOut.git
cd InOut

# Install dependencies
flutter pub get

# Only needed after changing the database schema (the generated file is committed)
dart run build_runner build --delete-conflicting-outputs

# Run locally (the default flavor is prod)
flutter run
```

Optional, to regenerate the app icon and launcher name:

```bash
dart run flutter_launcher_icons
dart run launcher_name:main
```

### Tests

Run `flutter test` to verify time and session calculations, database migrations, and the Calendar's responsive layout and month data.

---

## 🎛 Product Flavors

The project is configured with two Android product flavors:

- **`prod`**: production flavor (`com.sourish.in_out`)
- **`beta`**: beta flavor (`com.sourish.in_out.beta`, with a `-beta` version suffix)

Both install side by side. Debug builds add a `.debug` suffix to the application ID.

> Flavors are configured for Android only. `pubspec.yaml` sets `default-flavor: prod`, so a plain `flutter run` builds `prod`. iOS would need matching Xcode schemes, which are not set up.

### Running with Flavors

```bash
# List connected devices
flutter devices

# Run the production flavor
flutter run --flavor prod -d <device-id>

# Run the beta flavor
flutter run --flavor beta -d <device-id>
```

### Building Release Packages

```bash
# Release APK, production flavor
flutter build apk --flavor prod

# Release APK, beta flavor
flutter build apk --flavor beta
```

---

## 🌿 Project Status

- **Current state:** active, personal use
- **Known limitations:**
  - Android only: iOS is not built or tested, and has no flavor schemes
  - Release APKs target arm64 only, by design
  - No night shifts: a session cannot cross midnight
  - Device time is trusted, so changing the phone clock changes the data
  - CSV export only: there is no in-app import or restore
  - Tests cover time/session rules, working day & pace calculations, database migration, and Calendar layout/data

---

## ⚠️ Disclaimer

A personal project for tracking my own hours. It is not an attendance or payroll system, and it comes with no guarantees.

---

<div align="center">
  <small>Two taps a day. Everything else is calculated.</small>
</div>
