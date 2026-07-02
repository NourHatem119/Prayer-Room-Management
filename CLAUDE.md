# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Flutter implementation of a Mosque Prayer Display & Management System. See
`Mosque_Prayer_System_Specification.md` for the authoritative product spec and
`README.md` for surface status. Three surfaces are specified; **two are built**
(Display/Kiosk + Admin Web Dashboard) and the **Admin Mobile app is
intentionally deferred** — don't scaffold it unless asked.

## Commands

```powershell
# Run (single project, multiple entry points — pick the surface with -t)
flutter run -t lib/main_admin.dart   -d chrome    # admin web dashboard
flutter run -t lib/main_display.dart -d chrome    # kiosk display board
flutter run -t lib/main.dart         -d chrome    # dev launcher for either

flutter analyze                                   # static analysis (keep clean)
flutter test                                      # all tests
flutter test test/domain_test.dart                # one file
flutter test --plain-name "past-time lock"        # tests matching a name
flutter build web                                 # full web compile check (all trees)
```

The native Windows display build (`-d windows`) requires **Developer Mode**
enabled for plugin symlink support (`start ms-settings:developers`). Day-to-day
development is done on Chrome; the display also legitimately runs as a desktop
browser window.

## Architecture

**Mock-first, backend-agnostic.** The UI depends only on the abstract
`PrayerRepository` and `SettingsRepository` (`lib/src/data/`). The shared backend is **Cloud Firestore** (`FirestorePrayerRepository` /
`FirestoreSettingsRepository`), activated when Firebase `--dart-define` config
is supplied (see `docs/backend-setup.md`); otherwise the app falls back to the
in-memory `MockPrayerRepository`/`MockSettingsRepository` (or the display's
imported IDS schedule). The display wraps its repo in `CachingPrayerRepository`
— a locally-persisted, offline-capable mirror that refreshes as Firestore pushes
changes. **Never reach for a concrete backend from UI/controller code.**
`main_*.dart` pick the repositories via `tryFirebaseBackend(...)`.

**Entry points & wiring.** Each `main_*.dart` constructs the repositories +
services and injects them into a `ChangeNotifier` controller exposed via
`provider`. There is no DI framework — construction happens in `main()` and the
launcher (`lib/main.dart`) builds its own provider-wrapped copies of each
surface, so changes to a controller's constructor must be mirrored in up to
three call sites (`main_admin.dart`, `main_display.dart`, `main.dart`).

**Controllers own all state/business logic; widgets are dumb.**
- `DisplayController` (`src/display/`): resolves the current day **DB-first,
  Aladhan-API-fallback-second** (spec §7), recomputes on midnight rollover via
  `ClockService` day-change listeners, and derives next-prayer/countdown.
- `AdminController` (`src/admin/`): visible-month loading, manual edits, CSV
  import, settings — surfaces repository errors (e.g. past-time lock) as strings
  to the UI rather than throwing.

**Domain model invariants** (`src/models/`):
- `DayTime` is the only time type — strict `HH:MM`, no date/timezone. Use
  `DayTime.tryParse` everywhere times enter the system.
- `PrayerDay` stores Adhan **and** Jama'ah explicitly per prayer (spec forbids
  deriving them on the frontend). The **Jumu'ah override is a model concern**:
  use `effectiveZuhrJamaah` / `zuhrLabel`, which already substitute Jumu'ah on
  Fridays — don't special-case Friday in widgets.
- `PrayerSource` (csv/manual/api) tracks provenance and is shown in the grid.

**Spec rules enforced in the repository layer** (so any backend inherits them):
past-time lock (`PastTimeLockException` on edit/delete of past dates; imports
*skip* past rows instead of throwing) and 365-day `purgeExpired()` retention.
These are unit-tested in `test/domain_test.dart` — keep them green when changing
the data layer.

## Platform-conditional code

Two features need per-platform implementations behind conditional exports keyed
on `dart.library.js_interop`. Edit the matching impl, not just the entry file:
- **CSV file picking** (`src/services/csv_picker/`): web uses `package:web`;
  non-web is an unsupported stub. The admin dashboard is web-only.
- **Kiosk mode** (`src/display/kiosk/`): desktop uses `window_manager`
  (dart:io — must stay out of the web build) for borderless fullscreen + wake
  lock; web only engages the wake lock.

**Dependency constraint:** `file_picker` (win32 <6) is incompatible with
`wakelock_plus` (win32 ^6). `file_picker` was removed for this reason — don't
re-add it without resolving the win32 conflict; web CSV picking uses
`package:web` instead.

## Conventions

- State management is `provider` + `ChangeNotifier` only.
- Bilingual EN/AR is pervasive on the display: Arabic strings live on model
  extensions (`Prayer.ar`, `PrayerDay.zuhrLabelAr`) and Arabic text needs
  explicit `textDirection: TextDirection.rtl`. Note `intl` also exports a
  `TextDirection`; import it `hide TextDirection` where both are needed.
- `prefer_initializing_formals` is disabled project-wide (controllers inject
  into private fields). Keep `flutter analyze` at zero issues.
