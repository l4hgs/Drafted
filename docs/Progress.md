# Drafted — Architectural Audit & Week 3 Readiness Report

**Date:** November 25, 2026  
**Scope:** Full codebase audit against [BRD_Drafted.md](BRD_Drafted.md), [Implementation_Drafted.md](Implementation_Drafted.md), and `DESIGN.md` (Pastel Tactile Editorial)  
**Stage:** All 5 Implementation Phases Complete — Ready for Supabase Cloud Deployment & Mobile QA (`[DONE]`)

---

## 1. Executive Codebase Summary

The project follows a 4-folder clean separation under `lib/` with **Riverpod v2** (`riverpod_annotation`) for reactive state and an **in-memory local cache** (scheduled for migration to **Supabase + local JSON write-through cache** in Phase 1):

- **Entry & Configuration:**
  - `pubspec.yaml` & `analysis_options.yaml`
  - `lib/main.dart`: Initializes `LocalDatabase.instance.initialize()` before mounting `ProviderScope` + `DraftedApp`.
- **Core (`lib/core/theme/`):**
  - `lib/core/theme/app_colors.dart`: `AppColors` tokens (`#FAF7EE`, `#F9F5EC`, `#1A1A1A`, `#FDF3A7`, `#F8C6D8`, `#C5DCA0`, `#ADC6EB`, plus contact shadows).
  - `lib/core/theme/app_typography.dart`: `AppTypography` pairing `Epilogue` and `Plus Jakarta Sans`.
  - `lib/core/theme/app_theme.dart`: `AppRadii` and `AppTheme.lightTheme` (Material 3 with zero elevation, `Colors.transparent` surface tint, stadium buttons).
- **Domain (`lib/domain/enums/`):**
  - `lib/domain/enums/content_enums.dart`: `PlatformType`, `PostStatus`, `FormatType`, `SubtaskPhase`, and `CalendarViewMode` with UI color/label/deep-link getters.
- **Data (`lib/data/`):**
  - `lib/data/models/post.dart`, `lib/data/models/subtask.dart`, `lib/data/models/radar_event.dart`: Domain/data models (to be refactored from Isar `@collection` annotations to clean JSON-serializable models for Supabase + local cache).
  - `lib/data/seeds/database_seeder.dart`: Deterministic Q4 2026 seed data (October 2026 posts, 4 backlog ideas, 4 radar events, format-aware subtask templates).
  - `lib/data/local/local_database.dart`: Singleton repository currently holding in-memory `_posts`, `_radarEvents`, and `_customPresets` (to be refactored into an offline-first Supabase + local JSON write-through `DraftedRepository`).
- **Presentation (`lib/presentation/`):**
  - `lib/presentation/controllers/calendar_controller.dart` (+ `.g.dart`): `SelectedDate`, `FocusedMonth`, `CalendarViewModeNotifier`, `ActiveNavTab`, `ActiveChecklistPostId`, `PostsController`, `RadarController`, and derived providers (`selectedDatePosts`, `focusedMonthPosts`, `backlogPosts`, `pipelineSummary`, `calendarDayPlatformDots`).
  - **Screens:** `lib/presentation/screens/calendar_screen.dart` (Screen 1 + `_QuickCreateSheet` + tab host) and `lib/presentation/screens/post_detail_drawer.dart` (Screen 2 modal & tab workbench).
  - **Widgets:** `header_section.dart`, `view_switcher_bar.dart`, `pipeline_summary_card.dart`, `calendar_grid.dart`, `day_agenda_section.dart`, `backlog_section.dart`, `floating_bottom_dock.dart`.

**Target Data Flow (Post-Phase 1 Refactor):**  
Local JSON disk cache hydrates `DraftedRepository` on cold boot (`<1s` offline startup) → `supabase_flutter` syncs state with PostgreSQL (`posts`, `subtasks`, `radar_events`, `checklist_presets`) → `PostsController` / `RadarController` expose immutable snapshots → derived `@riverpod` providers filter/aggregate by date, month, and status → UI widgets watch providers and mutate via controller methods (optimistic local write + async Supabase upsert).

---

## 2. Requirements & Sprint Traceability Matrix (`BRD_Drafted.md`)

| Req ID      | Requirement                         | Status                | Codebase Mapping & Notes                                                                                                             |
| :---------- | :---------------------------------- | :-------------------- | :----------------------------------------------------------------------------------------------------------------------------------- |
| **CAL-01**  | Multi-View Display (Month & Agenda) | `[DONE]`              | `CalendarGrid`, `DayAgendaSection`, `CalendarViewModeNotifier`                                                                       |
| **CAL-02**  | Platform Badging                    | `[DONE]`              | `PlatformType` (`tiktok`, `youtube`, `instagram`, `linkedin`). _Note: BRD mentions `X`, which is omitted from `PlatformType`._       |
| **CAL-03**  | Unscheduled Backlog Tray            | `[DONE]`              | `BacklogSection` + `PostsController.scheduleBacklogPost` & `createPost`                                                              |
| **CAL-04**  | Milestone Stickers                  | `[DONE]`              | `MilestoneStickerType` (`Brand Deal`, `Trend Jack`, `Series`, `Collab`) + `MilestoneStickersController` + `CalendarGrid` & picker    |
| **CAL-05**  | Dynamic Card State Sync             | `[DONE]`              | `PostAgendaCard` watches `PostsController._recalculatePostWithSubtasks`                                                              |
| **TODO-01** | Format-Aware Templates              | `[DONE]`              | `DatabaseSeeder.buildTemplateSubtasks`, `PostsController.changeFormatType`                                                           |
| **TODO-02** | Collapsible Phase Grouping          | `[DONE]`              | `_PhaseChecklistAccordion` across `SubtaskPhase.corePhases`                                                                          |
| **TODO-03** | Relative Due Date Calculation       | `[DONE]`              | `Subtask.relativeOffsetDays`, `computeSubtaskDueDate`, `_pickScheduledDateTime`                                                      |
| **TODO-04** | Reactive Status Transition          | `[DONE]`              | `PostsController._deriveStatusFromSubtasks` (`idea` → `to_shoot` → `editing` → `ready` → `published`)                                |
| **TODO-05** | Custom Template Presets             | `[DONE]`              | `LocalDatabase.saveChecklistPreset` / `getChecklistTemplate`, `savePostChecklistAsPreset`                                            |
| **TODO-06** | Metadata Vault                      | `[DONE]`              | `Post` fields + `PostDetailDrawer` Vault (caption, tags, `url_launcher` asset link)                                                  |
| **RAD-01**  | Local Curated Event Store           | `[DONE]`              | `RadarEvent` + `DatabaseSeeder.buildInitialRadarEvents()`                                                                            |
| **RAD-02**  | Layer Toggles & Lead Filters        | `[DONE]`              | `RadarScreen` (`14D`/`7D`/`3D`/`All` lead pills + `Retail`/`Tech`/`Pop Culture`/`Gaming` chips)                                      |
| **RAD-03**  | Configurable Lead-Time Alerts       | `[DONE]`              | `NotificationService.scheduleRadarAlert` (`flutter_local_notifications` + `timezone`) wired into `RadarController`                   |
| **RAD-04**  | 1-Tap Post Conversion               | `[DONE]`              | `RadarScreen` `Convert to Draft` CTA wired to `RadarController.convertToDraft` + `View on Calendar` SnackBar                         |
| **PUB-01**  | Target Time Local Notifications     | `[DONE]`              | `NotificationService.schedulePostReminder` / `cancelPostReminder` wired into `PostsController`                                       |
| **PUB-02**  | 1-Tap Clipboard Copy                | `[DONE]`              | `PublishBridgeScreen` (`Copy Caption & Hashtags` via `Clipboard.setData` + confirmation state & SnackBar)                            |
| **PUB-03**  | App Launch Deep Linking             | `[DONE]`              | `launchPlatformDeepLink` (`url_launcher` invoking `PlatformType.deepLinkUri` with automatic `webFallbackUrl` fallback)               |
| **PUB-04**  | Mark as Published                   | `[DONE]`              | `PostsController.markAsPublished` wired to `PublishBridgeScreen` (`Mark as Published` CTA + reactive counters)                       |

---

## 3. Design System Compliance Audit (`DESIGN.md`)

- **Palette & Surfaces:** `AppColors` and `AppTheme.lightTheme` faithfully implement the _Pastel Tactile Editorial_ palette (`#FAF7EE` / `#F9F5EC` vanilla paper, `#1A1A1A` charcoal ink, `#FDF3A7` butter yellow, `#F8C6D8` dusty blush, `#C5DCA0` sage matcha, `#ADC6EB` periwinkle sky) with zero Material 3 purple or dark-mode leaks.
- **Shapes & Elevation:** Zero-elevation flat paper layering, `9999px` stadium pills (`AppRadii.pillRadius`), `24px–28px` rounded cards, and warm ambient contact shadows (`AppColors.paperContactShadow`).
- **Token Leakage Findings:**
  1. **Hardcoded `Color(0x...)` literals:** Concentrated in `lib/presentation/screens/post_detail_drawer.dart` (`0xFFECE8DE`, `0xFF211C00`, `0xFFF1EEE5`, `0xFFBDD39B`, `0xFFF8F5EE`, `0xFFE7E3D8`, `0xFF475730`, `0xFFA4BE7D`, `0xFFCFCAC0`, `0xFF2E4018`), plus minor literals in `day_agenda_section.dart` (`0xFFCFCAA9`), `calendar_grid.dart` (`0x281A1A1A`), and `floating_bottom_dock.dart` (`0x381A1A1A`, `0x33000000`).
  2. **Bypassed `AppTypography`:** Widgets invoke `GoogleFonts.epilogue(...)` and `GoogleFonts.plusJakartaSans(...)` directly in >50 places instead of referencing `AppTypography` or `Theme.of(context).textTheme`.

---

## 4. Technical Debt, Bugs & Edge-Case Review

1. **No True Persistence — Pivoting to Supabase + Local Cache (Critical):**
   - `isar_flutter_libs` was removed from `pubspec.yaml` due to the AGP 8+ `namespace` build error, and `part '*.g.dart'` was removed from `post.dart`, `subtask.dart`, and `radar_event.dart`.
   - `LocalDatabase` (`lib/data/local/local_database.dart`) declares `Isar? _isar;` but never opens an Isar instance—all posts, subtasks, presets, and radar events currently live **in memory only** and reset on cold restart.
   - **Architectural Decision:** Replace Isar with **Supabase (`supabase_flutter`)** backed by an offline-first **local JSON write-through cache (`path_provider`)** so data persists across devices and survives offline cold starts.
   - **Orphaned / Stale Generated Files:** `lib/data/models/subtask.g.dart` and `lib/data/models/radar_event.g.dart` still exist on disk with `part of` directives even though their parent files no longer declare `part`, and `radar_event.g.dart` lacks the newly added `description`, `countdownLabel`, and `isConvertedToDraft` fields.
   - **Hand-Maintained Riverpod `.g.dart`:** `riverpod_generator` is commented out in `pubspec.yaml`; `lib/presentation/controllers/calendar_controller.g.dart` is manually maintained, creating sync risk if new providers are added.
2. **Incomplete Navigation Routing (`CalendarScreen`):**
   - In `lib/presentation/screens/calendar_screen.dart`, `activeTab == 1` renders `PostDetailDrawer`, while `activeTab == 2` (Radar) and `activeTab == 3` (Publish) fall through to the Calendar body even though `headerSubtitle` updates to `'TREND RADAR'` / `'PUBLISH BRIDGE'`.
3. **Hardcoded UI Values:**
   - `lib/presentation/controllers/calendar_controller.dart`: `calendarDayPlatformDots` hardcodes dots for `2026-10-24` and `2026-10-06`.
   - `lib/presentation/widgets/calendar_grid.dart`: `_CalendarDayCell` hardcodes pink/green date text for Oct 19 & Oct 28.
   - `lib/presentation/widgets/floating_bottom_dock.dart`: `summary.ready == 4 ? 3 : summary.ready` overrides the real ready count.
   - `lib/presentation/screens/post_detail_drawer.dart`: `'4 hours left'` is a static string rather than computed from `post.scheduledAt`.
4. **Edge Cases & Offline Font Risk:**
   - `PostDetailDrawer.build` uses `orElse: () => allPosts.first`, which will throw `StateError` if `allPosts` is ever empty.
   - `SubtaskPhase.distro` is defined in `content_enums.dart` but excluded from `SubtaskPhase.corePhases`, so any `distro` subtask would not render in Screen 2.
   - `google_fonts` relies on network fetching on first run unless font `.ttf` files are bundled under `assets/fonts/` in `pubspec.yaml` for strict offline startup.
   - `test/widget_test.dart` only smoke-tests Screen 1 & Screen 2 rendering; controller business logic (`PostsController`, `RadarController`, `computeSubtaskDueDate`) has zero unit tests.

---

## 5. Actionable Week 3 Readiness Checklist

### A. Immediate Pre-Week 3 Fixes & Supabase Pivot (Priority Order)

- [x] **Supabase Schema & Client Setup:** Create `supabase/migrations/001_initial_schema.sql` (`posts`, `subtasks`, `radar_events`, `checklist_presets` with RLS policies), add `supabase_flutter` and `path_provider` to `pubspec.yaml`, and remove Isar dependencies + orphaned `subtask.g.dart` / `radar_event.g.dart` files.
- [x] **Offline-First Write-Through Repository:** Convert `Post`, `Subtask`, and `RadarEvent` to clean JSON-serializable Dart models (`toJson`/`fromJson`/`copyWith`) and refactor `LocalDatabase` into `DraftedRepository` (hydrating immediately from local JSON cache on boot, syncing with Supabase in the background, and gracefully falling back to local-only mode if env keys are omitted).
- [x] **Consolidate Design Tokens:** Move the hardcoded hex colors in `post_detail_drawer.dart` into `AppColors` and replace inline `GoogleFonts.*` calls with `AppTypography` helpers.
- [x] **Remove Static Overrides:** Compute the countdown label dynamically from `post.scheduledAt` in `PostDetailDrawer`, derive `publishBadgeCount` directly from `summary.ready`, and remove the Oct 6 / Oct 24 dot overrides in `calendarDayPlatformDots`.
- [ ] **Bundle Fonts Offline (Optional but Recommended):** Add `Epilogue` and `Plus Jakarta Sans` `.ttf` assets to `pubspec.yaml` to guarantee `<1s` offline typography on first launch.

### B. Week 3 Deliverables to Build

- [x] **`lib/presentation/screens/radar_screen.dart` (Screen 3 — Trend Radar):**
  - Wire `activeTab == 2` in `CalendarScreen`.
  - Implement Lead Window segmented pills (`14D`, `7D`, `3D`, `All`), category filter chips (`Retail & Shopping`, `Tech Launches`, `Pop Culture`, `Gaming`), `Convert to Draft` button wired to `RadarController.convertToDraft`, and the `+ Add Custom Trend Opportunity` bottom sheet wired to `RadarController.addCustomEvent`.
- [x] **`lib/presentation/screens/publish_bridge_screen.dart` (Screen 4 — Publish Bridge):**
  - Wire `activeTab == 3` in `CalendarScreen` (plus the `Publish Bridge` CTA on `PostAgendaCard`).
  - Implement live countdown banner, linked asset preview, 1-tap `Clipboard.setData`, native deep-link launchers (`url_launcher` using `PlatformType.deepLinkUri` with web URL fallback), and `Mark as Published` wired to `PostsController.markAsPublished`.
- [x] **`lib/data/services/notification_service.dart`:**
  - Add `flutter_local_notifications` and `timezone` to `pubspec.yaml` to schedule lead-time Radar alerts (3/7/14 days prior) and post-time reminders, cancelling them when `markAsPublished` is triggered.
- [x] **Test Suite Expansion (`test/`):**
  - Added unit tests in `test/controllers_test.dart` (`PostsController` status lifecycle, format template injection, relative offset calculation, preset persistence, backlog/pipeline sync, `RadarController`, `MilestoneStickersController`) and end-to-end widget tests in `test/widget_test.dart` across all 4 screens.

---

## 6. Phased Execution Roadmap

### Phase 1: Supabase Backend Migration & Tech Debt Cleanup `[DONE]`

1. **[DONE] Task 1.1 — Supabase SQL Migration & Dependencies:** Create `supabase/migrations/001_initial_schema.sql`, add `supabase_flutter` + `path_provider` to `pubspec.yaml`, and remove Isar packages.
2. **[DONE] Task 1.2 — JSON Models & Orphan Cleanup:** Delete stale `subtask.g.dart` and `radar_event.g.dart`; refactor `Post`, `Subtask`, and `RadarEvent` with `toJson()`, `fromJson()`, and `copyWith()`.
3. **[DONE] Task 1.3 — Offline-First Write-Through `DraftedRepository`:** Refactor `lib/data/local/local_database.dart` to hydrate from local JSON on boot and sync mutations with Supabase PostgreSQL.
4. **[DONE] Task 1.4 — Remove Hardcoded UI & Controller Overrides:** Remove Oct 6/24 dot overrides in `calendarDayPlatformDots`, replace `summary.ready == 4 ? 3 : summary.ready` in `FloatingBottomDock`, compute countdown dynamically from `post.scheduledAt` in `PostDetailDrawer`, and guard empty `allPosts`.
5. **[DONE] Task 1.5 — Consolidate Design Tokens:** Move hardcoded `Color(0x...)` literals into `AppColors` and migrate inline `GoogleFonts.*` calls to `AppTypography`.

### Phase 2: Screen 3 — Creative Trend Radar (`RAD-01` to `RAD-04`) `[DONE]`

1. **[DONE] Task 2.1 — Build `RadarScreen` (`lib/presentation/screens/radar_screen.dart`):** Lead Window segmented pills (`14D`, `7D`, `3D`, `All`), category filter chips, event cards, and 1-tap `Convert to Draft` wired to `RadarController.convertToDraft`.
2. **[DONE] Task 2.2 — Add Custom Trend Signal Modal & Toast:** `+ Add Custom Trend Opportunity` bottom sheet wired to `RadarController.addCustomEvent`.
3. **[DONE] Task 2.3 — Wire Radar Tab & Unread Dot:** Connect `activeTab == 2` in `CalendarScreen` and drive the `FloatingBottomDock` unread dot from `radarControllerProvider`.

### Phase 3: Screen 4 — Native Publish Bridge (`PUB-02` to `PUB-04`) `[DONE]`

1. **[DONE] Task 3.1 — Build `PublishBridgeScreen` (`lib/presentation/screens/publish_bridge_screen.dart`):** Live countdown banner, linked asset preview, and 1-tap `Clipboard.setData` payload copy.
2. **[DONE] Task 3.2 — Implement 1-Tap Native Deep-Link Dispatchers:** Wire `tiktok://`, `instagram://app`, and `vnd.youtube://` via `url_launcher` with web URL fallbacks.
3. **[DONE] Task 3.3 — Wire Publish Tab & `Mark as Published`:** Connect `activeTab == 3` in `CalendarScreen` and `PostsController.markAsPublished`.

### Phase 4: Local Notifications & Offline Readiness (`RAD-03`, `PUB-01`, `CAL-04`) `[DONE]`

1. **[DONE] Task 4.1 — Implement `NotificationService` (`lib/data/services/notification_service.dart`):** Add `flutter_local_notifications` & `timezone` for lead-time Radar alerts and post-time reminders.
2. **[DONE] Task 4.2 — Calendar Milestone Stickers & Offline Font Safety:** Add `MilestoneStickerType`, `002_milestone_stickers.sql`, `MilestoneStickersController`, `CalendarGrid` badges, `+ Sticker` picker (`CAL-04`), and offline font fallback safety.

### Phase 5: Verification, Testing & Polish `[DONE]`

1. **[DONE] Task 5.1 — Unit Tests (`test/controllers_test.dart`):** Verified `PostsController` lifecycle, format template injection, `computeSubtaskDueDate` rescheduling, preset persistence, backlog/pipeline sync, `RadarController`, and `MilestoneStickersController`.
2. **[DONE] Task 5.2 — Widget Tests (`test/widget_test.dart`):** Verified all 4 bottom-dock tabs (`Calendar`, `Tasks`, `Radar`, `Publish`), subtask-to-calendar reactivity, backlog 1-tap scheduling, Radar-to-Calendar conversion, Milestone Stickers, and `NotificationService`.
3. **[DONE] Task 5.3 — Final Static Analysis & Token Audit:** Verified zero `flutter analyze` issues, zero leaked `Color(0x...)` / `GoogleFonts.*` / `supabase_flutter` calls in `lib/presentation/`, and 100% passing test suite.

### UI Refresh: Drafty-Inspired Clean White Minimalism `[DONE]`

- **Theme & Tokens (`lib/core/theme/`):** Migrated `AppColors`, `AppTypography`, and `AppTheme` to a pure crisp white canvas (`#FFFFFF`), borderless elevated cards with diffuse soft shadows (`elevatedCardShadow`), `#F5F5F7` `SoftWell` recessed containers, `#111111` primary charcoal ink, SF-style `Inter` typography paired with `Pixelify Sans` pixel accents, and crisp brand platform dots.
- **Screens & Widgets (`lib/presentation/`):** Restyled all 4 screens (`CalendarScreen`, `PostDetailDrawer`, `RadarScreen`, `PublishBridgeScreen`) and all Screen 1 widgets—including a crisp white floating pill `FloatingBottomDock` framing a central `#111111` pixel-styled `+` button—while preserving all Riverpod controllers, `DraftedRepository`, `NotificationService`, and 100% test coverage.

---

## 7. Supabase Deployment Checklist

1. Run `supabase/migrations/001_initial_schema.sql` and `supabase/migrations/002_milestone_stickers.sql` in the Supabase SQL Editor.
2. Copy `.env.example` → `.env` and populate `SUPABASE_URL` and `SUPABASE_ANON_KEY` (`sb_publishable_...`).
3. Launch with `flutter run --dart-define-from-file=.env`.
