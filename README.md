# Mosque Prayer Display & Management System

Cross-platform digital signage and management system for mosque prayer times,
built with Flutter. This repository currently implements **two of the three**
surfaces described in the [specification](Mosque_Prayer_System_Specification.md):

| Surface | Status | Target |
| :--- | :--- | :--- |
| **Display / Kiosk** (read-only board) | ✅ Implemented | Desktop (Windows) / browser window |
| **Admin Web Dashboard** | ✅ Implemented | Web (laptops, desktops, tablets) |
| Admin Mobile App | ⏳ Deferred | iOS / Android |

The data layer is **mock-first**: an in-memory repository (`MockPrayerRepository`)
seeds ~45 days of data so both apps run immediately. All business rules
(past-time lock, 365-day retention, API fallback) live behind abstract
interfaces (`PrayerRepository`, `SettingsRepository`), so swapping in
Firebase/Firestore or Supabase later only changes persistence — not the UI.

## Running

Both surfaces share a single Flutter project with separate entry points:

```bash
# Admin dashboard (web)
flutter run -t lib/main_admin.dart -d chrome

# Display / Kiosk (browser window during dev)
flutter run -t lib/main_display.dart -d chrome

# Convenience launcher to open either from one process
flutter run -t lib/main.dart -d chrome
```

The native Windows desktop build of the display client requires **Developer
Mode** enabled (for plugin symlink support):

```bash
start ms-settings:developers   # enable Developer Mode, then:
flutter run -t lib/main_display.dart -d windows
```

## Project structure

```
lib/
  main.dart            # dev launcher (choose a surface)
  main_display.dart    # Kiosk entry point (fullscreen + wake-lock)
  main_admin.dart      # Admin dashboard entry point
  src/
    models/            # PrayerDay, DayTime, AppSettings, CalculationMethod
    data/              # PrayerRepository/SettingsRepository (+ mock impls), AladhanApi
    services/          # ClockService, HijriService, CsvService, CSV file picker
    display/           # Kiosk controller, screen, widgets, kiosk-mode helpers
    admin/             # AdminController, shell, pages (upload/grid/settings), dialogs
    theme/             # Shared light (admin) + dark (display) themes
test/                  # Domain logic + widget smoke tests
```

## Implemented features

**Display / Kiosk**
- Split-screen layout: larger "Beginning Times" (Adhan) pane + "Jama'ah" pane
- Synchronized live clock; auto-advance to next day at midnight
- Dual Gregorian + Hijri calendar (English & Arabic)
- Bilingual EN/AR typography (LTR + RTL)
- Jumu'ah override: Zuhr becomes "Jumu'ah" on Fridays
- Next-prayer highlight + countdown; Aladhan API fallback when no data exists
- Borderless fullscreen + Wake-Lock on desktop

**Admin Dashboard**
- CSV ingestion: drop-zone/file-pick + paste, validated against the spec schema
- Monthly grid view with per-date manual editing and past-date locking
- Settings: mosque identity, Aladhan parameters (lat/long, method), default
  Jama'ah offsets, fallback Jumu'ah time

## Swapping in a real backend

Replace the two mock lines in each entry point:

```dart
final prayers = MockPrayerRepository();   // -> FirestorePrayerRepository(...)
final settings = MockSettingsRepository(); // -> FirestoreSettingsRepository(...)
```

Implement `PrayerRepository` / `SettingsRepository` against Firestore or
Supabase. The 365-day `purgeExpired()` and past-time validation contracts are
already defined and unit-tested.
