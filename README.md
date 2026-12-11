<div align="center">

<img src="assets/drafted-logo.svg" alt="Drafted Logo" width="84" height="84" />

# `{ Drafted }`

**Plan it. Produce it. Ship it.**  
*An offline-first content calendar and production planner for multi-platform creators.*

<p>
  <img src="https://img.shields.io/badge/Platform-Android-111111?style=flat-square&logo=android&logoColor=white" alt="Platform: Android" />
  <img src="https://img.shields.io/badge/Flutter-3.x_&_Dart-111111?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/State-Riverpod_v2-111111?style=flat-square" alt="Riverpod v2" />
  <img src="https://img.shields.io/badge/Database-Supabase_PostgreSQL-111111?style=flat-square&logo=supabase&logoColor=white" alt="Supabase" />
</p>

</div>

---

## `[ 00 ]` Overview

Drafted is a content calendar and pre-production workflow app for creators publishing across **TikTok, YouTube, Instagram, and LinkedIn**. It works offline out of the box with local JSON persistence and syncs across devices via **Supabase Auth, PostgreSQL, and Realtime**.

Drafted also pairs directly with **[`Drafty`](https://github.com/l4hgs/Drafty)** (`Android + FastAPI`)—sharing the same user account and `posts` pipeline so voice-captured ideas structured in Drafty appear directly on your Drafted calendar and Publish Bridge.

---

## `[ 01 ]` App Preview

<div align="center">

| `01 · CALENDAR` | `02 · PRODUCTION TASKS` | `03 · TREND RADAR` | `04 · PUBLISH BRIDGE` |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/calendar.png" alt="Calendar Screen" width="210" /> | <img src="docs/screenshots/tasks.png" alt="Production Tasks Screen" width="210" /> | <img src="docs/screenshots/radar.png" alt="Trend Radar Screen" width="210" /> | <img src="docs/screenshots/publish.png" alt="Publish Bridge Screen" width="210" /> |
| Month & Agenda calendar with platform indicators, milestone stickers, and backlog staging. | Format-aware production checklists (`Pre-Prod`, `Production`, `Post-Prod`) and a Metadata Vault. | Rolling annual creator calendar with lead-window filters, custom signals, and 1-tap `Convert to Draft`. | Ready-to-publish queue with live countdown, 1-tap caption copy, and native app launch. |

</div>

---

## `[ 02 ]` Core Features

- **Editorial Calendar & Backlog Staging:**
  - Switch between Month and Agenda views with multi-platform indicators (`TikTok`, `YouTube`, `Instagram`, `LinkedIn`) and pipeline counts (`Scheduled`, `Ready`, `Published`).
  - Create scheduled slots with real timestamps, stage unscheduled ideas in the expandable Backlog tray, and pin **Milestone Stickers** (`Brand Deal`, `Trend Jack`, `Series`, `Collab`) directly from the quick-create sheet.
- **Format-Aware Production Checklists:**
  - Assign target platforms and switch between 4 workflow templates (`Short-Form Video`, `Carousel`, `Long Video`, `Brand Deal Integration`) with auto-injected subtasks and saveable custom presets.
  - Drag to reorder tasks, track progress across Pre-Production, Production, and Post-Production phases with automatic T-offset due dates, and manage captions, hashtags, and cloud asset links in the **Metadata Vault**.
- **Rolling Trend Radar:**
  - Built-in 35-milestone annual creator calendar anchored dynamically to the current date within a rolling 45-day window, automatically hiding past events and sorting chronologically.
  - Filter by Lead Window (`14D`, `7D`, `3D`, `All`) and Category (`Retail & Shopping`, `Tech Launches`, `Pop Culture`, `Gaming`), add/edit/dismiss custom signals, and convert any opportunity into a scheduled draft with platform, format, and time selection.
- **Native Publish Bridge:**
  - Switch across all ready posts, view live countdowns, copy formatted captions and hashtags in 1 tap, open native social apps (`TikTok`, `Instagram`, `YouTube`, `LinkedIn`) with automatic web fallbacks, and archive posts via `Mark as Published`.
- **Offline-First Sync, Deep Links & Reminders:**
  - Instant startup from local JSON storage (`drafted_cache.json`) with auth-gated Supabase PostgreSQL + Realtime sync (`auth.uid()::text = user_id`), `drafted://calendar` / `drafted://auth-callback` deep links, foreground resume sync, and local-timezone post & Radar alert notifications.

---

## `[ 03 ]` System Architecture

```mermaid
flowchart LR
    subgraph Client ["Flutter Android Client"]
        Auth["Supabase Auth (Email + Google OAuth)"] --> UI["Calendar / Tasks / Radar / Publish"]
        UI --> State["Riverpod v2 Controllers"]
        State --> Repo["DraftedRepository"]
        State --> Notif["NotificationService (Local Timezone Alerts)"]
        UI -->|url_launcher| Apps["TikTok / Instagram / YouTube / LinkedIn"]
    end

    subgraph Persistence ["Offline-First Write-Through Layer"]
        Repo <-->|Instant Boot & Offline Writes| Disk[("Local JSON Cache (path_provider)")]
        Repo <-->|Auth-Only RLS & Realtime Sync| DB[("Shared Supabase PostgreSQL")]
    end
```

---

## `[ 04 ]` Tech Stack

| Layer | Stack |
| :--- | :--- |
| **Mobile App (`lib/`)** | Flutter 3.x, Dart 3.3+ |
| **State Management** | Riverpod v2 (`flutter_riverpod`, `riverpod_annotation`) |
| **Auth, Persistence & Sync** | Local JSON write-through cache (`path_provider`) + `supabase_flutter` (PostgreSQL + Auth + Realtime) |
| **Notifications & Deep Links** | `flutter_local_notifications`, `timezone`, `url_launcher` |
| **Testing & QA** | `flutter_test`, `flutter_lints` |

---

## `[ 05 ]` Repository Structure

```text
Drafted/
├── assets/
│   └── drafted-logo.svg                 # App logo mark
├── lib/
│   ├── core/
│   │   ├── config/                      # SupabaseConfig (--dart-define environment loader)
│   │   └── theme/                       # App theme tokens
│   ├── domain/enums/                    # PlatformType, PostStatus, FormatType, SubtaskPhase, MilestoneStickerType
│   ├── data/
│   │   ├── local/                       # DraftedRepository (JSON write-through + auth-only Supabase sync)
│   │   ├── models/                      # Post, Subtask, RadarEvent
│   │   ├── seeds/                       # DatabaseSeeder (rolling 35-milestone Radar & workflow templates)
│   │   └── services/                    # NotificationService (local timezone alerts & Android 13+ permissions)
│   ├── features/auth/                   # DraftedAuthGate, AuthScreen, AccountSheet
│   ├── presentation/
│   │   ├── controllers/                 # Riverpod v2 controllers & derived providers
│   │   ├── screens/                     # CalendarScreen, PostDetailDrawer, RadarScreen, PublishBridgeScreen
│   │   └── widgets/                     # Shared navigation, calendar, backlog & toast widgets
│   └── main.dart                        # App bootstrap & repository initialization
├── android/app/src/main/                # AndroidManifest (deep links, app queries, permissions) & launcher icons
├── supabase/migrations/                 # Unified schema & auth-only RLS migrations (001–003)
├── test/                                # Unit & widget test suites
├── docs/
│   └── screenshots/                     # App screenshots (calendar, tasks, radar, publish)
├── .env.example                         # Environment variable template (no real keys)
├── .gitignore                           # Ignores .env, build outputs, APKs, keystores & local caches
└── pubspec.yaml
```

---

## `[ 06 ]` Getting Started

### 1. Configure Environment Variables
```powershell
copy .env.example .env
# Populate SUPABASE_URL and SUPABASE_ANON_KEY in .env (never commit .env)
```
> **Offline Mode:** If `.env` is omitted, Drafted automatically runs in local-only persistence mode.

### 2. Install Dependencies & Run Locally
```powershell
flutter pub get
flutter run --dart-define-from-file=.env
```

### 3. Build Release APK (Android)
```powershell
flutter build apk --release --dart-define-from-file=.env
```

---

## `[ 07 ]` Verification

```powershell
flutter analyze
flutter test
```
