<div align="center">

<img src="assets/drafted-logo.svg" alt="Drafted — The Stepped Calendar Tile Logo" width="84" height="84" />

# `{ Drafted }`

**Plan it. Produce it. Ship it.**  
*Offline-first pre-production content planning hub for multi-platform creators — blending frosted minimalist surfaces with crisp 1-bit pixel craft.*

<p>
  <img src="https://img.shields.io/badge/Status-Pre--Release_WIP-F59E0B?style=flat-square" alt="Status: Pre-Release WIP" />
  <img src="https://img.shields.io/badge/Flutter-3.x_&_Dart-111111?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/State-Riverpod_v2-111111?style=flat-square" alt="Riverpod v2" />
  <img src="https://img.shields.io/badge/Database-Supabase_PostgreSQL-111111?style=flat-square&logo=supabase&logoColor=white" alt="Supabase" />
  <img src="https://img.shields.io/badge/Tests-17%2F17_Passing-22C55E?style=flat-square" alt="Tests Passing" />
</p>

</div>

---

## `[ 00 ]` Project Status (Work in Progress)

> **Note:** Drafted is currently in **active pre-release (WIP)**. Core screens, offline-first local JSON + Supabase PostgreSQL sync, shared authentication with Drafty, the 1-bit pixel brand mark (**The Stepped Calendar Tile**), and the 17-test automated suite are implemented. Remaining UI/edge-case bug fixes are still underway — **no public APK release is published yet**.

- **Offline-First Cold Boot:** Runs cleanly out of the box using local JSON disk caching (`path_provider`), with authenticated cloud & Realtime sync via **Supabase**.
- **Companion to [`Drafty`](https://github.com/l4hgs/Drafty):** Shares the same Supabase Auth account (`auth.users`) and `posts` pipeline so voice-captured ideas scheduled in Drafty flow directly into Drafted's calendar and Publish Bridge.

---

## `[ 01 ]` The Four-Screen Creator Desk

Drafted organizes the entire creator workflow into four focused views framed by a title-only frosted-glass header and floating pixel-icon navigation dock:

<div align="center">

| `01 · CALENDAR` | `02 · PRODUCTION TASKS` | `03 · TREND RADAR` | `04 · PUBLISH BRIDGE` |
| :---: | :---: | :---: | :---: |
| Monthly & agenda views with multi-platform dots, pipeline summary, milestone stickers, and a 1-tap backlog staging tray. | Format-aware production checklists (`Pre-Prod`, `Production`, `Post-Prod`) with drag-to-reorder, relative T-offset due dates, and a Metadata Vault. | Curated & custom upcoming opportunities with lead-window filters (`14D`, `7D`, `3D`, `All`), category chips, and 1-tap `Convert to Draft`. | Distraction-free `PUB-04` execution hub with live countdown, Drafty sync handoff banner, 1-tap clipboard copy, native app deep-links, and `Mark as Published`. |

</div>

---

## `[ 02 ]` Core Features

- **Offline-First Write-Through Repository:** Hydrates immediately from local JSON storage (`path_provider`) on startup and syncs mutations asynchronously to Supabase PostgreSQL + Realtime (strictly auth-gated for RLS)—falling back cleanly to local-only mode when `.env` is omitted.
- **Interactive Editorial Calendar (`CAL-01` – `CAL-05`):** Switch between Month and Agenda views, inspect multi-platform indicators (`TikTok`, `Instagram`, `YouTube`, `LinkedIn`), pin **Milestone Stickers** (`Brand Deal`, `Trend Jack`, `Series`, `Collab`), and promote unscheduled backlog ideas onto any date in 1 tap.
- **Format-Aware Production Checklists (`TODO-01` – `TODO-06`):** Auto-inject tailored subtask templates (`Short-Form`, `Carousel`, `Brand Deal`, `Long Video`), reorder tasks via drag-and-drop, shift relative T-offset deadlines automatically on reschedule, save custom presets, and manage captions/tags/cloud asset links in the **Metadata Vault**.
- **Creative Trend Radar (`RAD-01` – `RAD-04`):** Filter curated and custom trend opportunities by lead time (`14D`, `7D`, `3D`, `All`) and niche category, schedule lead-time local alerts, and convert any signal directly into a dated calendar draft.
- **Native Publish Bridge (`PUB-01` – `PUB-04`):** Pair incoming Drafty-synced posts (`is_pushed_to_drafted`) with the 1-bit handoff banner, copy formatted captions and hashtags with 1 tap (`Clipboard.setData`), launch native social apps (`tiktok://`, `instagram://app`, `vnd.youtube://`, `linkedin://`) with automatic web URL fallbacks (`url_launcher`), and archive reminders via `Mark as Published`.
- **Frosted Minimalist UI & 1-Bit Pixel Craft:** Pure white surfaces (`#FFFFFF`), borderless soft-shadow elevation, `#F5F5F7` `SoftWell` containers, title-only frosted `BackdropFilter` glass header & floating bottom navbar, `Inter` + `Pixelify Sans` typography, custom `16×16` integer-snapped `PixelIcon` glyphs, and the `DraftedPixelLogo` (**The Stepped Calendar Tile**) across empty states, handoff banners, and Android adaptive launcher icons.

---

## `[ 03 ]` System Architecture

```mermaid
flowchart LR
    subgraph Client ["Flutter Client (Clean White Minimalist + 1-Bit Pixel Craft)"]
        Auth["Supabase Auth (Email + Google OAuth)"] --> UI["Calendar / Tasks / Radar / Publish"]
        UI --> State["Riverpod v2 Controllers"]
        State --> Repo["DraftedRepository"]
        State --> Notif["NotificationService (Local Alerts)"]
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
| **Mobile App (`lib/`)** | Flutter 3.x, Dart 3.3+, Material 3 (borderless soft-shadow theme) |
| **State Management** | Riverpod v2 (`flutter_riverpod`, `riverpod_annotation`) |
| **Auth, Persistence & Sync** | Local JSON write-through cache (`path_provider`) + `supabase_flutter` (PostgreSQL + Auth + Realtime) |
| **Notifications & Deep Links** | `flutter_local_notifications`, `timezone`, `url_launcher` |
| **Typography & Iconography** | `google_fonts` (`Inter` + `Pixelify Sans`) + `16×16` integer-snapped `DraftedPixelLogo` & `PixelIcon` (`CustomPainter`) |
| **Testing & QA** | `flutter_test` (17 unit & end-to-end widget tests), `flutter_lints` |

---

## `[ 05 ]` Repository Structure

```text
Drafted/
├── assets/
│   └── drafted-logo.svg                 # 1-bit pixel logo mark (The Stepped Calendar Tile)
├── lib/
│   ├── core/
│   │   ├── config/                      # SupabaseConfig (--dart-define environment loader)
│   │   └── theme/                       # AppColors, AppTypography, AppTheme & AppRadii
│   ├── domain/enums/                    # PlatformType, PostStatus, FormatType, SubtaskPhase, MilestoneStickerType
│   ├── data/
│   │   ├── local/                       # DraftedRepository (JSON write-through + auth-only Supabase sync)
│   │   ├── models/                      # Post, Subtask, RadarEvent (JSON-serializable)
│   │   ├── seeds/                       # DatabaseSeeder (deterministic starter data & templates)
│   │   └── services/                    # NotificationService (lead-time & post reminders)
│   ├── features/auth/                   # DraftedAuthGate, AuthScreen, AccountSheet
│   ├── presentation/
│   │   ├── controllers/                 # Riverpod v2 controllers & derived providers
│   │   ├── screens/                     # CalendarScreen, PostDetailDrawer, RadarScreen, PublishBridgeScreen
│   │   └── widgets/                     # HeaderSection, FloatingBottomDock, PixelIcon, CalendarGrid, etc.
│   ├── widgets/
│   │   └── drafted_logo.dart            # Reusable 16x16 1-bit DraftedPixelLogo CustomPainter
│   └── main.dart                        # App bootstrap & repository initialization
├── android/app/src/main/res/
│   ├── drawable/ic_launcher_*.xml       # Adaptive 1-bit pixel launcher icon (foreground + white background)
│   └── mipmap-anydpi-v26/               # Adaptive icon manifest
├── test/
│   ├── controllers_test.dart            # Unit tests for controllers & business logic
│   ├── drafty_handoff_test.dart         # Drafty-to-Drafted sync, handoff banner & logo tests
│   └── widget_test.dart                 # End-to-end widget tests across all 4 screens
├── docs/
│   ├── BRD_Drafted.md
│   ├── Implementation_Drafted.md
│   └── Progress.md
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
> **Offline Mode:** If `.env` is omitted, Drafted automatically runs in local-only persistence mode without crashing.

### 2. Install Dependencies & Run Locally
```powershell
flutter pub get
flutter run --dart-define-from-file=.env
```

---

## `[ 07 ]` Tests & Documentation

```powershell
# Static analysis (0 issues)
flutter analyze

# Full unit & widget test suite (17 tests)
flutter test
```

- **[Business Requirements Document](docs/BRD_Drafted.md)**
- **[Sprint Implementation Plan](docs/Implementation_Drafted.md)**
- **[Progress & Architecture Audit](docs/Progress.md)**
