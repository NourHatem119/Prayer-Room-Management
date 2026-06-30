# System Specification Document: Mosque Prayer Display & Management System

## 1. Product Overview
The purpose of this application is to provide a cross-platform digital signage and management system for Mosque prayer times. It facilitates the display of current and upcoming prayer times (Adhan and Jama'ah) on a dedicated monitor (Kiosk Mode) while allowing administrators to seamlessly manage, upload, and edit the schedule remotely via specialized web and mobile interfaces.

## 2. Technical Stack
* **Frontend:** Flutter (Dart). Chosen for its single-codebase compilation to iOS, Android, Web, and Desktop.
* **Backend & Database:** Firebase (Firestore) or Supabase. Chosen for real-time data synchronization, built-in offline caching, and simple authentication.
* **External APIs:** Aladhan API (`https://aladhan.com/prayer-times-api`) for fallback prayer time generation.

## 3. Role & Platform Segmentation

To maximize efficiency, the management features are split by device type to match the administrator’s natural workflow:

### 3.1. Admin Web Dashboard (Primary Admin Tool)
* **Target Device:** Laptops, Desktops, and Tablets.
* **Primary Focus:** Bulk operations and initial setup.
* **Key Features:**
  * **CSV File Ingestion:** A dedicated desktop-optimized file-drop zone to easily upload, parse, and validate monthly or yearly CSV files.
  * **Settings Panel:** Configuration of system-wide rules, including Aladhan API parameters (Latitude, Longitude, and Calculation Method) and fallback default Jama'ah offsets.
  * **Monthly Grid View:** A spreadsheet-style calendar view that allows rapid navigation and multi-date editing.

### 3.2. Admin Mobile App (Companion Admin Tool)
* **Target Device:** iOS and Android Smartphones.
* **Primary Focus:** High-speed, on-the-go adjustments and emergency overrides.
* **Key Features:**
  * **Quick-Edit Interface:** A mobile-first UI designed to let an Imam or mosque manager tap a single button to adjust today's or tomorrow's Jama'ah times in seconds.
  * **Push Notifications:** Alerts to remind admins if a new month is approaching and no CSV data has been uploaded yet.

### 3.3. Display Client / Kiosk (Read-Only)
* **Target Device:** Smart TVs, Mini-PCs (Raspberry Pi, etc.), or a dedicated desktop browser window.
* **Primary Focus:** 24/7 continuous display of the prayer board. No administration tools are visible on this interface.

## 4. Functional Requirements

### 4.1. Data Ingestion & Management
* **Primary Data Source (CSV Upload):** The system must accept a CSV file containing an entire month (or year) of explicit prayer times.
* **Manual Overrides:** Admins must be able to select any future date in the system and manually update individual Adhan or Jama'ah times.
* **Secondary Data Source (Auto-Fallback):** If no CSV data exists for a given date, the system will automatically fetch baseline Adhan times from the Aladhan API based on configured coordinates and calculation methods.

### 4.2. Validation & Retention Rules
* **Past Time Lock:** The system must validate edits against a reliable server clock. Admins cannot edit, alter, or delete any prayer time that has already occurred.
* **Data Retention Policy:** All uploaded and generated prayer data must be retained in the database for exactly 365 days after the date has passed. A scheduled background function will automatically purge records older than 1 year to optimize database size.

### 4.3. Date & Time Processing
* **Dual Calendar:** The system must accurately calculate and display both the Gregorian Date and the corresponding Islamic Hijri Date.
* **Live Clock:** A synchronized, high-visibility digital clock must run continuously on the display client.

## 5. UI/UX & Client Requirements

### 5.1. The Display Client (Kiosk Mode)
* **Layout:** A split-screen digital signage layout. One pane for "Jama'ah" (Congregation) times, and a larger pane for "Beginning Times" (Adhan).
* **Jumu'ah Override:** On Fridays, the "Zuhr" label and time must automatically update to display "Jumu'ah" at its specific allocated time.
* **Display Constraints:** The application must run in a borderless, full-screen mode, utilizing Wake-Lock APIs to prevent the device or display from sleeping. It must advance to the next day automatically at midnight.
* **Bilingual Typography:** Support for simultaneous Left-to-Right (English) and Right-to-Left (Arabic) text rendering.

## 6. Data Schema Definition

The application relies on an explicit data model defining both Adhan and Jama'ah times to prevent calculation errors on the frontend.

### 6.1. Expected CSV Structure (Option A)
The CSV parser must strictly expect the following columns formatted in 24-hour time (`HH:MM`).

| Column Name | Description |
| :--- | :--- |
| `Date` | Format: YYYY-MM-DD |
| `Fajr_Adhan` | Start time for Fajr |
| `Fajr_Jamaah` | Congregation time for Fajr |
| `Shorouq` | Sunrise time |
| `Zuhr_Adhan` | Start time for Zuhr |
| `Zuhr_Jamaah` | Congregation time for Zuhr |
| `Asr_Adhan` | Start time for Asr |
| `Asr_Jamaah` | Congregation time for Asr |
| `Maghrib_Adhan` | Start time for Maghrib |
| `Maghrib_Jamaah`| Congregation time for Maghrib |
| `Isha_Adhan` | Start time for Isha |
| `Isha_Jamaah` | Congregation time for Isha |
| `Jumuah_Jamaah` | Friday Congregation time |

## 7. Logic Flow: Data Retrieval (Frontend)

When the Display Client loads a specific date (`YYYY-MM-DD`), it executes the following sequence:
1. **Query Database:** Check Firestore/Supabase for a document matching `YYYY-MM-DD`.
2. **Display (If Found):** If the document exists, render the UI using this data.
3. **Fallback (If Not Found):** If the document does not exist, trigger an asynchronous call to the Aladhan API `/timings` endpoint using the Admin's saved geographic coordinates.
4. **Process Fallback:** Extract the `Fajr`, `Sunrise`, `Dhuhr`, `Asr`, `Maghrib`, and `Isha` times from the API response.
5. **Render Fallback:** Populate the Adhan times on the display. Jama'ah times will display an Admin-defined default offset (e.g., +15 mins) until manually updated.
