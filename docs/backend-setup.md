# Shared backend (Cloud Firestore)

The admin dashboard and the display kiosk share **one** Cloud Firestore
database. Admin writes the schedule/settings; the display **listens** for
changes (realtime) and keeps a **local on-disk cache** so it keeps working
offline and across restarts.

```
 Admin (write) ──▶ Firestore ──realtime push──▶ Display
                                   │
                                   └▶ CachingPrayerRepository ──▶ prayer_cache.json (local)
```

- `FirestorePrayerRepository` / `FirestoreSettingsRepository` — the shared source.
- `CachingPrayerRepository` — wraps the Firestore repo on the display: loads the
  cache first (instant/offline), then refreshes as Firestore pushes changes.
- Without Firebase config the app falls back to the local IDS/mock repositories,
  so `flutter run`/tests work with no setup.

## 1. Create the Firebase project

1. Firebase console → **Add project**.
2. **Build → Firestore Database → Create database** (production mode).
3. Register an app to get the config keys. Easiest:
   ```powershell
   dart pub global activate flutterfire_cli
   flutterfire configure     # pick your project; select Windows + Web
   ```
   This prints/writes the `apiKey`, `appId`, `messagingSenderId`, `projectId`.

## 2. Config

`flutterfire configure` generates `lib/firebase_options.dart`; `FirebaseBootstrap`
initializes from `DefaultFirebaseOptions.currentPlatform`. Just run normally:

```powershell
flutter run -t lib/main_display.dart -d windows
flutter run -t lib/main_admin.dart   -d chrome
```

If Firebase init fails (e.g. offline at launch), the app falls back to the local
IDS/mock repositories automatically.

## 3. Firestore data model

**Collection `prayer_days`** — one document per day, id = `YYYY-MM-DD`:

| field | type | example |
|---|---|---|
| `date` | string | `"2026-07-01"` (same as doc id; used for range queries) |
| `fajrAdhan`,`fajrJamaah`,`shorouq`,`zuhrAdhan`,`zuhrJamaah`,`asrAdhan`,`asrJamaah`,`maghribAdhan`,`maghribJamaah`,`ishaAdhan`,`ishaJamaah`,`jumuahJamaah` | string \| null | `"13:14"` (24h `HH:MM`) |
| `source` | string | `"csv" \| "manual" \| "api"` |

**Document `settings/app`** — the `AppSettings` map (`mosqueName`, `latitude`,
`longitude`, `method`, `tune`, `preferApi`, …).

No composite indexes are needed — the range query is a single-field `date`
filter with `orderBy(date)`, which Firestore indexes automatically.

## 4. Security rules

Only the **admin** writes (manual edits, CSV import, and the "Fetch from
Aladhan" button). The **display is read-only**. Target rules once admin auth is
added — public read, authenticated write:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /prayer_days/{day} { allow read: if true; allow write: if request.auth != null; }
    match /settings/app      { allow read: if true; allow write: if request.auth != null; }
  }
}
```

> ⚠️ Until admin Firebase Auth is wired up, `write: if request.auth != null`
> will reject the admin's writes. For an interim trial use
> `allow read, write: if true;` (open — tighten before going live).

## 5. Data population

No auto-seeding. The admin opens the dashboard, navigates to a month, and clicks
**Fetch from Aladhan** to fill that month's missing days from the tuned request
(`MonthlyScheduleFiller`). Precedence: it only writes **absent** days, so manual
edits (`source: manual`) and CSV imports (`source: csv`) always win over the API.

The display reads this data (DB-first). For any day the admin hasn't fetched
yet, it still shows a live Aladhan computation as a read-only fallback, so the
board is never blank.
