<div align="center">

<img src="assets/drafted-logo.svg" alt="Drafted Logo" width="112" height="112" />

# `{ Drafted }`

**Plan it. Produce it. Ship it.**  
_Offline-first content calendar and production planner for creators — seamlessly synced with [{ Drafty }](https://github.com/l4hgs/Drafty)._

<p>
  <a href="https://github.com/l4hgs/Drafted/releases/latest/download/app-release.apk"><img src="https://img.shields.io/badge/Download-Android_APK_v1.0.0-111111?style=flat-square&logo=android&logoColor=white" alt="Download Android APK" /></a>
  <a href="https://github.com/l4hgs/Drafty"><img src="https://img.shields.io/badge/Companion-Drafty_Voice_AI-111111?style=flat-square&logo=kotlin&logoColor=white" alt="Drafty Companion Repo" /></a>
  <img src="https://img.shields.io/badge/Flutter-3.x_&_Dart-111111?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/State-Riverpod_v2-111111?style=flat-square&logo=dart&logoColor=white" alt="Riverpod v2" />
  <img src="https://img.shields.io/badge/Database-Supabase_Auth_%2B_Postgres-111111?style=flat-square&logo=supabase&logoColor=white" alt="Supabase" />
</p>

</div>

---

## `[ 00 ]` Download & Ecosystem

- **Android App (APK):** [**Download `app-release.apk`**](https://github.com/l4hgs/Drafted/releases/latest/download/app-release.apk) _(or browse [All Releases](https://github.com/l4hgs/Drafted/releases/latest))_
  1. Tap the download link on your Android phone.
  2. Open `app-release.apk` and allow **Install unknown apps** for your browser if prompted.
  3. Sign in with **Google** or **Email + Password** (use the same account as Drafty to sync your pipeline automatically).
- **Companion Voice AI App:** [**`l4hgs/Drafty`**](https://github.com/l4hgs/Drafty) — capture voice memos on the go, let Drafty structure hooks, scripts, and schedules, and sync them straight onto your Drafted calendar.

---

## `[ 01 ]` Core Features

<div align="center">

| `01 · Calendar & Backlog` | `02 · Production Tasks` | `03 · Trend Radar` | `04 · Publish Bridge` |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/calendar.png" alt="Calendar Screen" width="210" /> | <img src="docs/screenshots/tasks.png" alt="Production Tasks Screen" width="210" /> | <img src="docs/screenshots/radar.png" alt="Trend Radar Screen" width="210" /> | <img src="docs/screenshots/publish.png" alt="Publish Bridge Screen" width="210" /> |

</div>

- **Editorial Calendar & Backlog Staging:** Switch between Month and Agenda views with multi-platform indicators (`TikTok`, `YouTube`, `Instagram`, `LinkedIn`) and live pipeline counts (`Scheduled`, `Ready`, `Published`). Use the `+` quick-create sheet to schedule posts with real timestamps, stage unscheduled ideas in the expandable Backlog tray, or pin **Milestone Stickers** (`Brand Deal`, `Trend Jack`, `Series`, `Collab`) on any date.
- **Format-Aware Production Workbench:** Assign target platforms on a single row and switch between 4 checklist templates (`Short-Form Video`, `Carousel`, `Long Video`, `Brand Deal Integration`) with auto-injected subtasks and saveable custom presets. Track progress across expanded Pre-Production, Production, and Post-Production phases with drag-to-reorder tasks, automatic T-offset due dates, and a **Metadata Vault** for captions, hashtags, and cloud asset links.
- **Rolling Trend Radar:** Built-in 35-milestone annual creator calendar anchored dynamically to the current date within a rolling 45-day window—automatically hiding past events and sorting chronologically. Filter by Lead Window (`14D`, `7D`, `3D`, `All`) and Category (`Retail & Shopping`, `Tech Launches`, `Pop Culture`, `Gaming`), add/edit/dismiss custom signals, and convert opportunities directly into scheduled drafts with platform, format, and time selection.
- **Native Publish Bridge:** Switch across all ready posts, view live countdowns, copy formatted captions and hashtags in 1 tap, open native social apps (`TikTok`, `Instagram`, `YouTube`, `LinkedIn`) with automatic web fallbacks, and archive completed posts via `Mark as Published`.
- **Offline-First Resilience & Local Reminders:** Cold-boots immediately from local JSON storage (`drafted_cache.json`), syncs changes asynchronously to Supabase PostgreSQL + Realtime, and schedules device-local timezone notifications for upcoming posts and Radar lead alerts.

---

## `[ 02 ]` Companion Integration — `{ Drafted }` ↔ [`Drafty`](https://github.com/l4hgs/Drafty)

Drafted and [**Drafty**](https://github.com/l4hgs/Drafty) form a single creator ecosystem connected through a **shared Supabase project** and **unified single-account authentication**:

1. **One Account for Both Apps (`Supabase Auth`):**
   - Sign up or sign in once with **Email + Password** or **Google OAuth** (`drafted://auth-callback`, `drafty://auth-callback`, and HTTPS email confirmation via `https://drafty-vh1d.onrender.com/auth/verified`).
   - Both apps share the same `auth.uid()` identity across `user_profiles` and `posts`.
2. **Automatic Drafty → Drafted Pipeline Sync:**
   - When a voice draft is scheduled in Drafty (`POST /api/v1/containers/{id}/schedule-to-drafted`), it upserts directly into Drafted's `public.posts` table with its selected hook, target platforms, format type, caption, hashtags, and scheduled time.
   - Drafted receives live updates via **Supabase Realtime** and auto-syncs whenever the app returns to the foreground (`AppLifecycleState.resumed`).
3. **1-Tap App Handoff & Preset Hydration:**
   - Tapping **View in Drafted →** in Drafty launches Drafted directly via package intent or the `drafted://calendar` deep link.
   - Unscheduled Drafty posts surface in **Backlog Staging**, and opening a Drafty-synced post with 0 subtasks automatically applies your checklist template for its format.

---

## `[ 03 ]` System Architecture

```mermaid
flowchart LR
    subgraph Companion ["Drafty Companion App (Kotlin + FastAPI)"]
        Drafty["Voice Capture & AI Structuring\n(l4hgs/Drafty)"]
    end

    subgraph Cloud ["Shared Supabase Cloud"]
        DB[("Supabase PostgreSQL\n+ Auth + Strict RLS + Realtime")]
    end

    subgraph Client ["Drafted Android (Flutter + Riverpod v2)"]
        Auth["Supabase Auth\n(Email + Google OAuth)"] --> UI["Calendar / Tasks / Radar / Publish"]
        UI --> State["Riverpod v2 Controllers"]
        State --> Repo["DraftedRepository"]
        State --> Notif["NotificationService\n(Local Timezone Alerts)"]
        Repo <-->|Instant Boot & Offline Writes| Disk[("Local JSON Cache\n(path_provider)")]
        UI -->|url_launcher| Apps["TikTok / Instagram / YouTube / LinkedIn"]
    end

    Drafty -->|"Upsert public.posts"| DB
    Repo <-->|"auth.uid Sync + Realtime"| DB
```

---

## `[ 04 ]` Security & Privacy

- **Strict Row-Level Security (RLS):** Migration [`003_harden_rls_auth_only.sql`](supabase/migrations/003_harden_rls_auth_only.sql) enforces `auth.uid() IS NOT NULL AND auth.uid()::text = user_id` across `posts`, `subtasks`, `radar_events`, `checklist_presets`, and `milestone_stickers`.
- **Collision-Safe User-Scoped IDs & Clean Sign-Out:** Remote records use user-scoped IDs to prevent cross-account primary-key conflicts. Signing out stops Realtime subscriptions and wipes local cached data (`drafted_cache.json`) so sessions never leak across accounts.
- **Android Hardening:** `android:allowBackup="false"`, explicit Android 11+ `<queries>` for social app handoffs, and Android 13+ runtime `POST_NOTIFICATIONS` permission handling.

---

## `[ 05 ]` Tech Stack

| Layer | Stack |
| :--- | :--- |
| **Mobile App (`lib/`)** | Flutter 3.x, Dart 3.3+, Material 3 |
| **State Management** | Riverpod v2 (`flutter_riverpod`, `riverpod_annotation`) |
| **Auth, Persistence & Sync** | Local JSON write-through cache (`path_provider`) + `supabase_flutter` (PostgreSQL, Auth, Realtime) |
| **Notifications & Deep Links** | `flutter_local_notifications`, `timezone`, `url_launcher` |
| **Companion App** | [{ Drafty }](https://github.com/l4hgs/Drafty) (Kotlin, Jetpack Compose, FastAPI, OpenAI) |

---

## `[ 06 ]` Repository Structure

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
├── supabase/migrations/
│   ├── 001_initial_schema.sql           # Drafty core tables
│   ├── 002_unified_drafted_and_auth.sql # Drafted tables + auth.users trigger + unified RLS
│   └── 003_harden_rls_auth_only.sql     # Strict auth.uid()-only RLS hardening
├── test/                                # Unit & widget test suites
├── docs/
│   └── screenshots/                     # App screenshots for README showcase
├── .env.example                         # Environment variable template (no real keys)
├── .gitignore                           # Ignores .env, build outputs, APKs, keystores & local caches
└── pubspec.yaml
```

---

## `[ 07 ]` Getting Started

### 1. Shared Supabase Database & Auth Setup

1. Run the SQL migrations in order inside your Supabase **SQL Editor**:
   - [`supabase/migrations/001_initial_schema.sql`](supabase/migrations/001_initial_schema.sql)
   - [`supabase/migrations/002_unified_drafted_and_auth.sql`](supabase/migrations/002_unified_drafted_and_auth.sql)
   - [`supabase/migrations/003_harden_rls_auth_only.sql`](supabase/migrations/003_harden_rls_auth_only.sql)
2. In **Supabase Dashboard → Authentication → Providers**, enable **Email** and **Google**.
3. In **Authentication → URL Configuration**:
   - **Site URL:** `https://drafty-vh1d.onrender.com/auth/verified`
   - **Redirect URLs:** `drafted://auth-callback`, `drafty://auth-callback`, `https://drafty-vh1d.onrender.com/auth/verified`

### 2. Configure Environment Variables

```powershell
copy .env.example .env
# Populate SUPABASE_URL and SUPABASE_ANON_KEY in .env (never commit .env)
```

> **Offline Mode:** If `.env` is omitted, Drafted runs in local-only persistence mode automatically.

### 3. Run Locally or Build Release APK

```powershell
# Install dependencies & run
flutter pub get
flutter run --dart-define-from-file=.env

# Build shareable Android release APK
flutter build apk --release --dart-define-from-file=.env
```

### 4. Static Analysis & Tests

```powershell
flutter analyze
flutter test
```

- **[Companion App Repository — Drafty](https://github.com/l4hgs/Drafty)**
