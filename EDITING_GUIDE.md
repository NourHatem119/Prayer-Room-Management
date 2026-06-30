# Editing & Design Guide

A practical map of **where to change things by hand** in this codebase, plus how
the pieces fit together. For the terse agent-facing version see `CLAUDE.md`;
this file is the human walkthrough.

---

## 1. How it fits together (architecture)

```
                         ┌──────────────────────────┐
   main_display.dart ──▶ │  DisplayController        │ ──▶ DisplayScreen (kiosk board)
   main_admin.dart   ──▶ │  AdminController          │ ──▶ AdminShell (upload/grid/settings)
   main.dart (launcher)  └──────────┬───────────────┘
                                    │ depends only on interfaces
                          ┌─────────▼──────────────────────────────┐
                          │ PrayerRepository / SettingsRepository  │  (lib/src/data/)
                          │   ▸ MockPrayerRepository  (in-memory)   │
                          │   ▸ MockSettingsRepository              │
                          └─────────┬──────────────────────────────┘
                                    │ fallback when a date is missing
                          ┌─────────▼──────────┐
                          │ AladhanApi (HTTP)  │  api.aladhan.com
                          └────────────────────┘

  Services (lib/src/services/): ClockService · HijriService · CsvService · csv_picker
  Models   (lib/src/models/):   PrayerDay · DayTime · AppSettings
```

**Mental model:**
- **Widgets are dumb.** They read a controller via `provider` and render. Put
  logic in the controller, not the widget.
- **Controllers** (`DisplayController`, `AdminController`) hold state and call
  the repositories. They never know which backend is behind the interface.
- **Repositories** are the only place that talks to storage. The spec rules
  (past-time lock, 365-day purge) live here, so any future backend inherits
  them.
- **Display data flow:** `DisplayController._reload()` asks the repo for today;
  if absent it calls `AladhanApi` and flags `usingFallback`. It re-runs when
  `ClockService` reports a midnight rollover or the repo/settings streams emit.

**The 3-call-site rule:** repositories/controllers are constructed in
`main_admin.dart`, `main_display.dart`, **and** `lib/main.dart` (the launcher
builds its own copies). If you change a controller's constructor, update all
three.

---

## 2. Design / styling cookbook

### Colors & themes — `lib/src/theme/app_theme.dart`
All brand colors are constants at the top of `AppTheme`:

| Constant | Used for |
| :--- | :--- |
| `primary`, `primaryDark` | header gradient, admin app bar, seed color |
| `accent` (gold) | section titles, highlights, Arabic text |
| `displayBg` | kiosk background |
| `paneAdhan`, `paneJamaah` | the two display panes |

`AppTheme.admin()` = light theme (dashboard); `AppTheme.display()` = dark theme
(kiosk). Change fonts/shape/input styling here once and both reflect it.

### Display board layout — `lib/src/display/display_screen.dart`
- **Pane sizes:** in `_Body`, the Adhan pane is `flex: 3`, Jama'ah is `flex: 2`.
  Swap the order of the two `Expanded`s to flip left/right.
- **Prayer row text sizes:** in `_PrayerRow` — label `fontSize: 34`, time
  `fontSize: 40`, Arabic `fontSize: 30`. The "next prayer" highlight box is here
  too (`highlighted` branch).
- **Header:** `_Header` holds mosque name (EN/AR), the `LiveClock`, and the dual
  date. **Footer:** `_Footer` shows the next-prayer countdown + the API-fallback
  badge.
- **Clock size:** `LiveClock(fontSize: ...)` — set in `_Header`. The widget
  itself is `lib/src/display/widgets/live_clock.dart`.

### Text content / wording
- English prayer labels & "Sunrise": `Prayer.en` in `lib/src/models/prayer_day.dart`.
- Arabic prayer labels: `Prayer.ar` (same file).
- "Beginning Times" / "Jama'ah" pane titles: literals in `_Body` of
  `display_screen.dart`.
- Jumu'ah label substitution: `PrayerDay.zuhrLabel` / `zuhrLabelAr` — **edit
  here, not in widgets** (Friday logic is centralized).

> RTL note: Arabic widgets pass `textDirection: TextDirection.rtl`. In files
> that also import `intl`, import it `hide TextDirection` (intl exports a
> conflicting one).

---

## 3. Common manual edits (data & behavior)

| I want to change… | File → identifier |
| :--- | :--- |
| Default mosque name / coordinates / calc method / offsets | `lib/src/models/app_settings.dart` → `AppSettings.defaults()` |
| Which Aladhan calculation methods appear in Settings | `app_settings.dart` → `CalculationMethod` enum (add a row: `name(apiCode, 'Label')`) |
| Default Jama'ah offset when none set | `app_settings.dart` → `offsetFor()` fallback (`15`) |
| Seeded demo data (range / times) | `lib/src/data/mock_prayer_repository.dart` → `_seed()` range and `_syntheticDay()` |
| Retention window (365 days) | `mock_prayer_repository.dart` → `retentionDays` |
| Past-time lock behavior | `mock_prayer_repository.dart` → `_isPastDate()` and the guards in `upsertDay`/`deleteDay`/`importDays` |
| CSV columns the parser expects | `lib/src/services/csv_service.dart` → `requiredColumns` (+ map them in `parse()` and `template()`) |
| Downloadable CSV template content | `csv_service.dart` → `CsvService.template()` |
| Aladhan endpoint / timeout / query params | `lib/src/data/aladhan_api.dart` → `_base`, `timingsFor()` |
| How API Adhan → Jama'ah is derived on fallback | `aladhan_api.dart` → `AladhanApi.toPrayerDay()` |
| Hijri date format (EN/AR), Arabic month names | `lib/src/services/hijri_service.dart` |
| Gregorian date format | `display_screen.dart` → `DateFormat('EEEE, d MMMM yyyy')` in `_Header` |
| Next-prayer / countdown logic | `lib/src/display/display_controller.dart` → `nextPrayer()`, `countdown()` |
| Kiosk fullscreen / wake-lock (desktop) | `lib/src/display/kiosk/kiosk_desktop.dart` |
| Kiosk behavior (web) | `lib/src/display/kiosk/kiosk_web.dart` |
| Admin nav items / page order | `lib/src/admin/admin_shell.dart` → `_pages`, `_titles`, `NavigationRail` destinations |
| Grid columns / locked-row styling | `lib/src/admin/pages/grid_page.dart` → `_GridTable._headers`, `_buildRow()` |
| Day edit dialog fields | `lib/src/admin/widgets/day_editor_dialog.dart` |
| Settings form fields | `lib/src/admin/pages/settings_page.dart` |

### Adding a new editable time field end-to-end
1. Add the field to `PrayerDay` (constructor, `copyWith`, the `adhanFor`/
   `jamaahFor` switch if it's a prayer).
2. Map its CSV column in `CsvService` (`requiredColumns` + `parse()` + `template()`).
3. Add an input row in `DayEditorDialog`.
4. Surface it in `display_screen.dart` and/or `grid_page.dart`.
5. Add/extend a case in `test/domain_test.dart`.

---

## 4. Swapping the mock backend for real data

The whole app is wired to interfaces, so going live is contained:

1. Implement `PrayerRepository` and `SettingsRepository`
   (`lib/src/data/*_repository.dart`) against Firestore or Supabase. Honor the
   existing contracts: `getDay`/`getRange`, past-time lock in
   `upsertDay`/`deleteDay`, skip-past in `importDays`, `purgeExpired()`, and a
   `watch()` stream that emits on change (the display listens to it for realtime
   updates).
2. Replace these two lines in **each** entry point (`main_admin.dart`,
   `main_display.dart`, `lib/main.dart`):
   ```dart
   final prayers = MockPrayerRepository();    // -> your impl
   final settings = MockSettingsRepository();  // -> your impl
   ```
3. Run `flutter test` — the past-time-lock and retention tests double as a
   contract spec for your implementation.

No widget or controller changes are required.

---

## 5. Gotchas

- **Don't re-add `file_picker`.** It pins `win32 <6` and collides with
  `wakelock_plus` (`win32 ^6`). Web CSV picking uses `package:web` in
  `lib/src/services/csv_picker/`.
- **Conditional files come in pairs.** `csv_picker/` and `kiosk/` each have a
  web impl and a non-web impl behind a `dart.library.js_interop` export. Edit
  the matching implementation — editing only the entry file does nothing.
- **Windows native build** needs Developer Mode (`start ms-settings:developers`).
  Dev on Chrome until then.
- **Keep `flutter analyze` at zero issues** and `flutter test` green before
  considering a change done; `flutter build web` is the fastest full-compile
  check across all platform-conditional code.
