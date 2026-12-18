# { Drafted }

**Plan it. Produce it. Ship it.** — An offline-first content calendar and pre-production planning application for multi-platform creators.

| Attribute              | Details                                                                                                  |
| :--------------------- | :------------------------------------------------------------------------------------------------------- |
| **Course / Context**   | Flutter & Dart Mobile Application Development                                                            |
| **Repository**         | `l4hgs/Drafted` (Companion Ecosystem: `l4hgs/Drafty`)                                                    |
| **Tech Stack Summary** | Flutter 3.x, Dart `>=3.3.0 <4.0.0`, Riverpod v2, Local JSON Cache, Supabase (Auth, PostgreSQL, Realtime) |

---

## 1. Project Description

Independent and multi-platform content creators frequently manage their production workflows across disconnected tools—using separate note-taking apps for ideas, spreadsheets for editorial calendars, generic to-do lists for filming and editing checklists, and manual reminders for publishing deadlines. This fragmentation increases cognitive overhead and often causes missed posting windows or overlooked seasonal trends, especially when creators work in low-connectivity environments such as on-location shoots or during travel.

**{ Drafted }** addresses this problem by consolidating the entire pre-production and scheduling lifecycle into a single, offline-first Android mobile application built with Flutter and Dart. The application is designed for short-form and multi-platform creators publishing across TikTok, YouTube, Instagram, and LinkedIn, as well as solo operators managing brand deals, recurring series, and collaborations. By persisting all records immediately to a local JSON write-through cache (`drafted_cache.json`), Drafted cold-boots instantaneously and supports full offline editing without network dependency.

End-to-end, a creator begins by staging unscheduled ideas in an expandable Backlog tray or assigning posts to specific dates and timestamps on the Editorial Calendar, optionally pinning Milestone Stickers (`Brand Deal`, `Trend Jack`, `Series`, `Collab`). Each post opens into a format-aware Production Workbench containing Pre-Production, Production, and Post-Production checklists with T-offset due dates and a Metadata Vault for captions, hashtags, and cloud asset links. Creators can also monitor upcoming cultural and industry events via a rolling 45-day Trend Radar and convert opportunities directly into scheduled drafts. Once production is complete, the Publish Bridge provides live countdowns, one-tap caption and hashtag copying, and native deep-linking into social platforms, while authenticated users benefit from automatic background synchronization with Supabase and companion voice-to-calendar handoffs from **Drafty**.

---

## 2. Objectives

### General Objective

Design and develop an offline-first mobile pre-production and content scheduling application for multi-platform creators using Flutter and Dart.

### Specific Objectives

1. **Design** a responsive, tactile editorial user interface in Flutter (Material 3) featuring interactive Month and Agenda calendar views, live pipeline counters, and custom typography.
2. **Implement** predictable, reactive state management in Dart using Riverpod v2 (`flutter_riverpod` and `riverpod_annotation`) across calendar, production task, trend radar, and publishing workflows.
3. **Develop** an offline-first persistence layer using a local JSON write-through cache (`path_provider`) that enables instant application startup and reliable offline writes.
4. **Integrate** Supabase Authentication (Email/Password and Google OAuth), PostgreSQL with strict Row-Level Security (RLS), and Supabase Realtime for user-scoped multi-device synchronization and companion integration with Drafty.
5. **Provide** device-local timezone notifications (`flutter_local_notifications` and `timezone`) for upcoming post deadlines and Trend Radar lead alerts, alongside native social application handoffs (`url_launcher`).

---

## 3. Features

| Feature                                        | Description                                                                                                                                                                                                                                                                                                                                                                      | Key Module / Screen                                                                                                                             |
| :--------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :---------------------------------------------------------------------------------------------------------------------------------------------- |
| **Editorial Calendar & Backlog Staging**       | Provides Month and Agenda calendar views with multi-platform indicators (`TikTok`, `YouTube`, `Instagram`, `LinkedIn`), live pipeline summary counts (`Scheduled`, `Ready`, `Published`), quick-create scheduling, an expandable Backlog tray for unscheduled ideas, and date-pinned Milestone Stickers (`Brand Deal`, `Trend Jack`, `Series`, `Collab`).                        | `CalendarScreen` (`lib/presentation/screens/calendar_screen.dart`), `CalendarGrid`, `BacklogSection`, `DayAgendaSection`, `PipelineSummaryCard` |
| **Format-Aware Production Workbench**          | Supports single-row platform assignment and four checklist templates (`Short-Form Video`, `Carousel`, `Long Video`, `Brand Deal Integration`) with saveable custom presets, auto-injected subtasks, drag-to-reorder items across Pre-Production, Production, and Post-Production phases, T-offset due dates, and a Metadata Vault for captions, hashtags, and cloud asset links. | `PostDetailDrawer` (`lib/presentation/screens/post_detail_drawer.dart`)                                                                         |
| **Rolling Trend Radar**                        | Tracks a built-in 35-milestone annual creator calendar dynamically anchored to a rolling 45-day window that hides past events and sorts chronologically, with Lead Window (`14D`, `7D`, `3D`, `All`) and Category (`Retail & Shopping`, `Tech Launches`, `Pop Culture`, `Gaming`) filters, custom signal management, and one-tap conversion into scheduled drafts.               | `RadarScreen` (`lib/presentation/screens/radar_screen.dart`), `DatabaseSeeder`                                                                  |
| **Native Publish Bridge**                      | Lists ready-to-publish posts with live countdowns, one-tap formatted caption and hashtag copying, native social app launching (`TikTok`, `Instagram`, `YouTube`, `LinkedIn`) with automatic web fallbacks, and `Mark as Published` archiving.                                                                                                                                    | `PublishBridgeScreen` (`lib/presentation/screens/publish_bridge_screen.dart`)                                                                   |
| **Offline-First Persistence & Cloud Sync**     | Cold-boots from local JSON storage (`drafted_cache.json`), operates standalone when unconfigured, and synchronizes asynchronously with Supabase PostgreSQL and Realtime on resume (`AppLifecycleState.resumed`) when authenticated.                                                                                                                                              | `DraftedRepository` (`lib/data/local/local_database.dart`), `SupabaseConfig`                                                                    |
| **Unified Authentication & Companion Handoff** | Supports Email/Password and Google OAuth sign-in via `drafted://auth-callback`, enforces `auth.uid()`-scoped access, wipes local cache on sign-out, and receives scheduled voice-memo drafts and `drafted://calendar` deep links from the Drafty companion app.                                                                                                                  | `DraftedAuthGate`, `AuthScreen`, `AccountSheet` (`lib/features/auth/`)                                                                          |
| **Local Timezone Notifications**               | Schedules device-local reminders for upcoming scheduled posts and Trend Radar lead alerts, handling Android 13+ runtime `POST_NOTIFICATIONS` permissions.                                                                                                                                                                                                                        | `NotificationService` (`lib/data/services/notification_service.dart`)                                                                           |

---

## 4. Screenshots

### Editorial Calendar & Backlog View

![Editorial Calendar and Backlog](./docs/screenshots/calendar.png)  
_Demonstrates the Month and Agenda calendar interface with multi-platform post indicators, live pipeline status counts, milestone stickers, and the expandable Backlog tray._

### Format-Aware Production Workbench

![Production Tasks Workbench](./docs/screenshots/tasks.png)  
_Demonstrates the post detail drawer with format checklist templates, phase-grouped subtasks (Pre-Production, Production, Post-Production), T-offset due dates, and the Metadata Vault._

### Rolling Trend Radar

![Rolling Trend Radar](./docs/screenshots/radar.png)  
_Demonstrates the rolling 45-day creator milestone feed with Lead Window and Category filters, custom signal controls, and direct draft conversion._

### Native Publish Bridge

![Native Publish Bridge](./docs/screenshots/publish.png)  
_Demonstrates the ready-post switcher, live publish countdown, one-tap caption and hashtag copying, and native social platform handoff controls._

### Authentication & Account Management

![Authentication Screen](./docs/screenshots/auth.png)  
_Demonstrates the Email/Password and Google OAuth sign-in flow used to establish unified `auth.uid()` synchronization across Drafted and Drafty._

---

## 5. Tools & Technologies Used

| Category                       | Tool / Technology                               | Version / Role in Project                                                                                                                             |
| :----------------------------- | :---------------------------------------------- | :---------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Frontend / Mobile**          | Flutter & Dart SDK                              | Flutter 3.x, Dart `>=3.3.0 <4.0.0`; cross-platform mobile framework, Material 3 UI, and sound null safety                                             |
| **Frontend / Mobile**          | `table_calendar`                                | `^3.1.3`; interactive Month and Agenda calendar rendering                                                                                             |
| **Frontend / Mobile**          | `google_fonts`                                  | `^6.2.1`; editorial typography styling                                                                                                                |
| **Frontend / Mobile**          | `intl`                                          | `^0.19.0`; date, time, and countdown formatting                                                                                                       |
| **Frontend / Mobile**          | `flutter_local_notifications` & `timezone`      | `^18.0.1` & `^0.10.0`; device-local scheduled reminders and timezone resolution                                                                       |
| **Frontend / Mobile**          | `url_launcher`                                  | `^6.3.1`; native social app deep-linking and web fallback handoffs                                                                                    |
| **Backend / Database**         | Supabase (PostgreSQL, Auth, Realtime, RLS)      | Shared cloud database, Email/Google OAuth, Realtime subscriptions, and `auth.uid()`-enforced Row-Level Security (`001`–`003` SQL migrations)          |
| **Backend / Database**         | `supabase_flutter`                              | `^2.8.4`; Flutter client SDK for Supabase Auth, PostgreSQL queries, and Realtime streams                                                              |
| **APIs / AI Services**         | Drafty Companion Ecosystem (`l4hgs/Drafty`)     | External companion app (Kotlin, Jetpack Compose, FastAPI, OpenAI) that structures voice memos and upserts scheduled drafts into shared `public.posts` |
| **State Management / Storage** | `flutter_riverpod` & `riverpod_annotation`      | `^2.6.1`; reactive state management controllers and derived providers                                                                                 |
| **State Management / Storage** | `path_provider` & `dart:convert`                | `^2.1.5`; offline-first local JSON write-through cache (`drafted_cache.json`)                                                                         |
| **Development & Design Tools** | `flutter_lints`, `build_runner`, `flutter_test` | `^4.0.0`, `^2.4.13`, SDK test runner; static analysis, Riverpod code generation, and unit/widget testing                                              |
| **Development & Design Tools** | Git & GitHub                                    | Version control, release APK distribution, and repository hosting                                                                                     |
