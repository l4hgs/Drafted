# **Business Requirements Document (BRD)**

**Project Name:** Drafted

**Document Version:** 2.0 (Flutter Frontend-First / Local-First Revision)

**Target Date:** Q4 2026

**Status:** Approved / Ready for Development

## **1\. Executive Summary**

### **1.1 Project Overview**

**Drafted** is a lightweight, local-first pre-production content planning application built with Flutter. Designed specifically for solo digital creators, the application eliminates administrative clutter, remote server latency, and third-party API dependencies by focusing entirely on client-side execution. It unifies visual schedule mapping, format-aware production to-dos, proactive lead-time trend alerts, and a frictionless native publishing bridge into a single, offline-ready mobile workspace.

### **1.2 Problem Statement**

* **Fragmented Pre-Production:** Creators use generic notes and disconnected to-do apps that fail to reflect creator workflows (e.g., distinguishing between scripting, filming, editing, and publishing stages).

* **Rigid Checklists:** Standard task managers treat all posts identically, forcing users to manually rebuild checklists whether producing a 15-second short-form video or an elaborate multi-slide carousel.

* **Missed Cultural & Shopping Trends:** Standard calendar alerts notify users on the day of an event—far too late to plan, record, and edit relevant content.

* **Network & Storage Friction:** Existing tools rely heavily on remote backends, mandatory cloud storage for multi-gigabyte video files, and fragile social media auto-posting APIs that risk account throttling or upload failures.

### **1.3 Solution & Value Proposition**

Drafted provides a client-side command center featuring:

1. **Interactive Visual Calendar:** Glanceable multi-platform schedule mapping, visual stickers, and instant idea staging.

2. **Dynamic, Format-Aware To-Do Engine:** Smart checklists that adapt based on post format, automatically compute relative production deadlines, and reactively transition post statuses.

3. **Proactive Trend & Holiday Radar:** Curated, toggleable event layers delivering alerts 3 to 14 days in advance to preserve creative lead times.

4. **Frictionless Native Publishing Bridge:** A focused execution screen providing 1-tap clipboard copying and deep links to native mobile social applications.

5. **Zero Cloud/File Overhead:** 100% local persistence with no video hosting, completely eliminating duplicate downloads and remote server latency.

## **2\. Project Scope & Boundary Analysis**

### **2.1 In-Scope**

* **Cross-Platform Mobile Application:** Native iOS and Android builds developed via Flutter with local-first responsiveness.

* **Visual Calendar & Scheduling:** Custom monthly grid, day/agenda post list, platform badges, and milestone stickers.

* **Unscheduled Backlog Tray:** Quick-capture idea staging drawer with 1-tap calendar assignment.

* **Format-Aware Dynamic Checklists:** Production templates (Short-Form Video, Carousel, Brand Deal) with collapsible phases and relative milestone offsets.

* **Relative Deadline Calculation:** Automated shifting of subtask due dates when a post card is rescheduled.

* **Curated Local Event Radar:** Pre-seeded database of retail, tech, cultural, and global holidays with configurable advance notifications.

* **Native Publish Bridge:** Device-level push notifications, 1-tap clipboard copying for captions/tags, and deep links into social apps.

* **Local Persistence Engine:** Embedded local database (Isar/Hive/Drift) storing all metadata, states, and settings entirely on-device.

### **2.2 Out-of-Scope (Version 2.0 Limitations)**

* **No Remote Cloud Backend:** Omission of remote auth, external relational databases, and multi-user cloud synchronization for the initial release.

* **No Direct Social Auto-Posting:** Direct API publishing (via Meta Graph, TikTok, or YouTube APIs) is excluded; publishing is executed natively by the creator.

* **No Video/Media Binary Hosting:** Drafted does not upload, store, or process raw or rendered video files. External assets are referenced purely via URLs (e.g., Google Drive, iCloud).

* **No In-App Video/Photo Editing:** Excludes trimming, color grading, audio mixing, or timeline editing.

* **No AI Text Generation:** Excludes automated caption/hook generators and script summarizers to keep the interface fast, private, and deterministic.

## **3\. Stakeholder & Target Audience Persona**

* **Primary Persona:** Solo Short-Form Video Creator (TikTok, IG Reels, YouTube Shorts).

* **Secondary Persona:** Multi-Format Content Creator & Brand Ambassador (producing carousels, sponsored integrations, and video logs).

* **Core Frustrations:** Forgetting seasonal hooks, missing production milestones, managing repetitive task lists across apps, and juggling device clipboards when publishing.

* **Goal:** A fast, private, offline-first execution dashboard to see the entire month's content pipeline and track production stages without server lag.

## **4\. Functional Requirements**

### **4.1 Production Calendar & Visual Scheduling (CAL)**

| Req ID | Requirement Description | Priority |
| :---- | :---- | :---- |
| **CAL-01** | **Multi-View Display:** The system shall provide a Month grid view and a Day/Agenda list view displaying scheduled post cards. | High |
| **CAL-02** | **Platform Badging:** The system shall allow tagging post cards with platform tokens (TikTok, IG Reels, YT Shorts, X, LinkedIn) rendered with dedicated accent colors. | High |
| **CAL-03** | **Unscheduled Backlog Tray:** The system shall maintain an idea staging drawer from which unassigned ideas can be assigned directly to dates on the calendar. | High |
| **CAL-04** | **Milestone Stickers:** Users shall be able to place visual milestone markers (Brand Deal, Trend Jack, Series, Collab) directly onto calendar dates. | Medium |
| **CAL-05** | **Dynamic Card State Sync:** Calendar cards shall reactively reflect production status (Idea, To Shoot, Editing, Ready, Published) and percentage completion based on underlying checklist progress. | High |

### **4.2 Dynamic Content To-Do Engine (TODO)**

| Req ID | Requirement Description | Priority |
| :---- | :---- | :---- |
| **TODO-01** | **Format-Aware Templates:** The system shall dynamically inject specific checklist structures upon format selection (e.g., Short-Form Video, Carousel, Brand Deal). | High |
| **TODO-02** | **Collapsible Phase Grouping:** Checklist items shall visually group into structured phases: *Pre-Production*, *Production*, and *Post-Production*. | Medium |
| **TODO-03** | **Relative Due Date Calculation:** Subtasks shall support relative offset deadlines (e.g., Script due $T-3$ days, Shoot due $T-2$ days). Rescheduling the post shall dynamically shift all relative subtask deadlines in sync. | High |
| **TODO-04** | **Reactive Status Transition:** Checking off subtasks shall automatically advance post status: \$0\\%\$ $\rightarrow$ Idea; Pre-Prod/Prod $\rightarrow$ To Shoot / Editing; \$100\\%\$ Pre-Post $\rightarrow$ Ready; Native Post $\rightarrow$ Published. | High |
| **TODO-05** | **Custom Template Presets:** Users shall be able to save modified checklist structures as reusable custom presets. | Medium |
| **TODO-06** | **Metadata Vault:** Each post shall store title, target time, draft caption, formatted hashtags, and an external cloud asset URL (e.g., Google Drive link). | High |

### **4.3 Trend & Holiday Radar (RAD)**

| Req ID | Requirement Description | Priority |
| :---- | :---- | :---- |
| **RAD-01** | **Local Curated Event Store:** The system shall bundle a pre-seeded local dataset of commercial shopping events, tech milestones, and cultural holidays. | High |
| **RAD-02** | **Layer Toggles:** Users shall be able to toggle radar categories on and off (e.g., US Retail, Tech, Pop Culture). | High |
| **RAD-03** | **Configurable Lead-Time Alerts:** The system shall schedule local notifications at user-defined offsets ($3$, $7$, or $14$ days before the event) rather than day-of alerts. | High |
| **RAD-04** | **1-Tap Post Conversion:** Each radar card shall include a button to instantly convert the event into a scheduled calendar draft card with the event title pre-filled. | High |

### **4.4 "Publish Ready" Native Execution Bridge (PUB)**

| Req ID | Requirement Description | Priority |
| :---- | :---- | :---- |
| **PUB-01** | **Target Time Local Notifications:** The system shall schedule on-device local notifications that trigger at the post's scheduled date and time. | High |
| **PUB-02** | **1-Tap Clipboard Copy:** The execution modal shall provide a single action to copy the entire caption and hashtag block to the OS clipboard. | High |
| **PUB-03** | **App Launch Deep Linking:** The modal shall invoke platform URI schemes (tiktok://, instagram://, vnd.youtube://) to open target apps directly, falling back to web URLs if the app is missing. | High |
| **PUB-04** | **Mark as Published:** Tapping "Mark as Published" shall set post progress to 100%, update the calendar badge to green, and archive remaining notifications. | High |

## **5\. Non-Functional & Technical Requirements**

### **5.1 Architecture & Performance**

* **Framework:** Flutter (Dart) targeting native iOS and Android runtimes.

* **State Management:** Flutter Riverpod (v2) ensuring sub-50ms optimistic state updates and zero dropped frames during navigation and calendar scrolling.

* **Storage Engine:** Embedded local database (Isar or Hive) providing ACID compliance, zero network latency, and microsecond query resolution.

* **Notification Reliability:** Native device scheduling via flutter\_local\_notifications, eliminating reliance on remote push services or background network pings.

### **5.2 Efficiency & Footprint**

* **Zero Binary Bloat:** The database shall store strictly textual metadata, status integers, and timestamps. No binary video uploads will touch local app storage.

* **Local-First Availability:** 100% of core features—calendar navigation, checklist toggling, post creation, and radar browsing—must operate fully offline.

### **5.3 UX & Visual Design Guidelines**

* **Productive Minimalism:** Dark-mode primary palette (deep charcoal/slate backgrounds) utilizing platform accents (TikTok cyan/pink, Instagram gradient, YouTube red) for high-contrast glanceability.

* **Low-Friction Creation:** Transitioning from an unassigned idea to a scheduled, templated calendar post must take no more than 3 user taps.

## **6\. Success Metrics & Key Performance Indicators (KPIs)**

| Metric | Target | Rationale |
| :---- | :---- | :---- |
| **Post Completion Rate** | \$\\ge 75\\%\$ of scheduled posts marked Published | Verifies that structured checklists convert ideas into executed posts. |
| **Radar-to-Draft Conversion** | \$\\ge 20\\%\$ of radar alerts converted to calendar drafts | Confirms that advance lead-time notifications provide genuine planning value. |
| **Workflow Efficiency** | $\leq 50ms$ checklist-to-status UI update latency | Demonstrates the performance benefit of an embedded local database over cloud sync. |
| **App Startup Speed** | $\leq 1.0s$ cold start time to active calendar view | Ensures frictionless, immediate access for quick creator brain-dumps. |

1. 

