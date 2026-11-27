

### **Updated Flutter Frontend Tech Stack**

| Layer | Technology | Selection Rationale |
| :---- | :---- | :---- |
| **Framework** | **Flutter (Dart)** | Single codebase compiling natively to iOS and Android with 60–120 FPS performance, custom painter support for calendars, and smooth gesture control. |
| **State Management** | **Flutter Riverpod (v2)** | Compile-safe, reactive state management ideal for optimistic checklist toggling, progress recalculations, and calendar cell updates without boilerplate. |
| **Local Database** | **Isar Database** *(or Hive / Drift)* | Ultra-fast, ACID-compliant local NoSQL/Object database written in Rust. Executes queries on local threads in microseconds with zero network dependency. |
| **Calendar UI Engine** | **table\_calendar** (custom-styled) | Robust foundation for customizable monthly/weekly grids, custom cell builders, multi-event badges, and gesture detection. |
| **Local Notifications** | **flutter\_local\_notifications** | Schedules precise on-device reminders for lead-time radar events and target posting hours without needing an external FCM server or push gateway. |
| **Device Integrations** | **url\_launcher** & **flutter/services** | Handles platform URI scheme deep linking (tiktok://, instagram://, vnd.youtube://) and native 1-tap clipboard manipulation. |
| **Asset Linking** | Direct URL validation / System browser | Validates and launches cloud asset links (Google Drive, iCloud, Dropbox) directly via device web intents. |

### **Local Object Models (Isar / Hive Schema)**

Instead of remote SQL tables, data is stored locally in typed objects:

Dart

```
// Local Post Model
class Post {
  Id id = Isar.autoIncrement;
  late String title;
  late String platform;        // 'tiktok', 'reels', 'shorts', 'x', 'linkedin'
  late String formatType;      // 'short_video', 'carousel', 'long_video', 'brand_deal'
  late DateTime scheduledAt;
  late String status;          // 'idea', 'to_shoot', 'editing', 'ready', 'published'
  String? captionText;
  String? hashtags;
  String? externalAssetUrl;
  final subtasks = IsarLinks<Subtask>();
}

// Local Subtask Model
class Subtask {
  Id id = Isar.autoIncrement;
  late String title;
  late String phase;           // 'pre_prod', 'prod', 'post_prod', 'distro'
  late bool isCompleted;
  late int relativeOffsetDays; // e.g., -3 means due 3 days before scheduledAt
  late int orderIndex;
}

// Local Pre-Seeded Holiday/Event Model
class RadarEvent {
  Id id = Isar.autoIncrement;
  late String title;
  late DateTime date;
  late String category;        // 'retail', 'tech', 'pop_culture', 'global'
  late int defaultLeadDays;    // e.g., 7 or 14
}
```

### **Updated 3-Week Flutter Implementation Plan (Frontend & Local-First)**

#### **Sprint Focus Breakdown**

* **Week 1:** Flutter project scaffolding, Isar DB schemas, interactive month/week calendar canvas, and unscheduled backlog tray.

* **Week 2:** Content detail drawer, format-aware dynamic to-dos, relative date offset shift logic, and reactive status pill transitions.

* **Week 3:** Pre-seeded local radar event feed, flutter\_local\_notifications scheduling, the "Publish Ready" execution modal, and cross-platform mobile testing.

### **Week 1: Project Setup & Interactive Calendar Canvas**

* **Day 1: Project Scaffolding & Local Database**

  * Initialize the Flutter project with Flutter Riverpod and Isar DB.

  * Define schemas (Post, Subtask, RadarEvent) and run code generators (build\_runner).

  * Implement an app-wide dark theme adhering to productive minimalism (deep charcoal backgrounds, high-contrast typography, platform accent colors).

* **Day 2: Month Calendar Grid with Custom Builders**

  * Integrate and style table\_calendar with custom cell builders.

  * Implement date cell indicators: platform color dots, scheduled post count, and visual milestone stickers (Brand Deal, Trend Jack).

* **Day 3: Day/Agenda Post List & Animations**

  * Build the daily post card list below the calendar grid for the selected day.

  * Add card progress bars and status badges (Idea, To Shoot, Editing, Ready, Published).

* **Day 4: Unscheduled Idea Backlog Tray**

  * Build a collapsible bottom sheet or slide-out drawer housing unscheduled post ideas.

  * Implement quick-assignment: tap a backlog item to assign it to the currently selected calendar date.

* **Day 5: Platform & Milestone Tagging Widgets**

  * Build reusable tag chips for platform switching (TikTok, IG Reels, YT Shorts, X, LinkedIn).

  * Create custom milestone sticker pickers to pin visual accents to calendar dates.

### **Week 2: Dynamic To-Do Engine & Metadata Drawer**

* **Day 6: Post Detail Modal & Metadata Inputs**

  * Create the slide-up modal bottom sheet for post editing.

  * Add inputs for Title, Time, Platform picker, Caption text area, Hashtag block, and External Asset URL.

* **Day 7: Format-Aware Smart Template Injector**

  * Write Riverpod providers to automatically generate default checklists when a post format is picked:

    * *Short-Form Video:* Hook & script $\rightarrow$ Film A/B-roll $\rightarrow$ Edit cut & captions $\rightarrow$ Trending audio.

    * *Carousel:* Outline copy $\rightarrow$ Graphic design $\rightarrow$ Cover hook graphic test.

    * *Brand Deal:* Injects compliance items: Talking points review $\rightarrow$ Brand approval $\rightarrow$ Disclosure tags.

* **Day 8: Relative Subtask Date Shifting**

  * Implement the offset calculator for subtasks (e.g., Script due at $T-3$ days, Shoot due at $T-2$ days).

  * Build reactive update logic: when a post’s scheduledAt date changes in Isar, dynamically recalculate all relative subtask due dates.

* **Day 9: Reactive Lifecycle & Status Progression**

  * Structure checklist tasks under visual collapsible phases: **Pre-Production**, **Production**, **Post-Production**.

  * Implement auto-status progression in Riverpod:

    * \$0\\%\$ done $\rightarrow$ Idea

    * Pre-production / Production tasks checked $\rightarrow$ To Shoot / Editing

    * All pre-post tasks checked $\rightarrow$ Ready

    * Final publish action checked $\rightarrow$ Published

  * Reflect badge and progress bar changes instantly on the calendar grid using Riverpod listeners.

* **Day 10: Custom Templates & Inline Task Editing**

  * Allow inline task creation, reordering (ReorderableListView), and deletion.

  * Add "Save Current Checklist as Custom Preset" stored locally in Isar.

### **Week 3: Radar Engine, Publish Execution & Polish**

* **Day 11: Pre-Seeded Local Trend & Holiday Radar**

  * Bundle a local JSON asset containing curated 2026/2027 holidays, commercial shopping seasons, and cultural dates.

  * Seed this JSON into the local Isar database on initial app launch.

  * Build the Radar screen with filter chips (US Retail, Tech, Pop Culture) and countdown tags (e.g., *"14 days away"*).

  * Add the \+ Create Content Card button on radar items to generate a pre-titled draft card on that date.

* **Day 12: Local Push Notifications Setup**

  * Initialize flutter\_local\_notifications for iOS and Android.

  * Configure lead-time notification schedules: trigger local alerts $3$, $7$, or $14$ days before a radar event.

  * Schedule daily posting alerts targeting the user’s exact post time (*"Time to post: \[Title\]"*).

* **Day 13: "Publish Ready" Modal & System Integrations**

  * Build the distraction-free Publish Modal triggered at post time.

  * Integrate **1-Tap Clipboard Copy** using Clipboard.setData(ClipboardData(text: captionAndTags)).

  * Implement **App Launchers** with url\_launcher:

    * Instagram: instagram://app

    * TikTok: snssdk1128:// or tiktok://

    * YouTube: vnd.youtube://

  * Add fallback logic to launch device web browsers if native apps are not installed.

* **Day 14: Published State & History Filter**

  * Wire the "Mark as Published" button: marks post status as Published, completes all subtasks, turns the calendar badge green, and schedules no further alerts.

  * Add a quick filter toggle on the calendar to switch between "Active Pipeline" and "Published Log".

* **Day 15: Cross-Platform Testing & Performance Audit**

  * Profile UI frame rates using Flutter DevTools to ensure zero dropped frames during calendar gestures and sheet transitions.

  * Verify background notification triggers and clipboard persistence across physical iOS and Android test devices.

