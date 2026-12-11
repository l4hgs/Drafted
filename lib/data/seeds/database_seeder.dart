import '../models/post.dart';
import '../models/radar_event.dart';
import '../models/subtask.dart';

/// Local-first database seeder for **Drafted**.
///
/// Seeds scheduled content slots, format-aware subtasks, unscheduled backlog
/// ideas, milestone stickers, and trend radar events dynamically anchored to
/// the real current date (`DateTime.now()`).
abstract final class DatabaseSeeder {
  /// Default focused month on startup (first day of the current month).
  static DateTime get initialFocusedMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  /// Default selected focus day on startup (today, midnight local time).
  static DateTime get initialSelectedDate {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static String _formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Generates format-aware default subtasks for a given [FormatType]
  /// structured across the 3 collapsible production phases:
  /// - Phase 1: Pre-Production (`SubtaskPhase.pre_prod`)
  /// - Phase 2: Production & Filming (`SubtaskPhase.prod`)
  /// - Phase 3: Post-Production & Polish (`SubtaskPhase.post_prod`)
  static List<Subtask> buildTemplateSubtasks(
    FormatType format, {
    int completedCount = 0,
  }) {
    final templates = switch (format) {
      FormatType.short_form => [
          ('Hook & Script Breakdown', SubtaskPhase.pre_prod, -3),
          ('Lighting & Audio Test', SubtaskPhase.pre_prod, -2),
          ('B-Roll Shot List', SubtaskPhase.pre_prod, -2),
          ('Primary A-Roll Talking Head', SubtaskPhase.prod, -1),
          ('Overhead Macro B-Roll Clips', SubtaskPhase.prod, -1),
          ('Rough Cut & 9:16 Aspect Framing', SubtaskPhase.post_prod, 0),
          ('Sound Design & Dynamic Captions', SubtaskPhase.post_prod, 0),
          ('Color Grade & Export 4K 60fps', SubtaskPhase.post_prod, 0),
        ],
      FormatType.carousel => [
          ('Outline 7-Slide Narrative Arc', SubtaskPhase.pre_prod, -3),
          ('Draft Slide Microcopy & CTA', SubtaskPhase.pre_prod, -2),
          ('Design Editorial Typography Slides', SubtaskPhase.prod, -2),
          ('Capture Custom Product Still Frames', SubtaskPhase.prod, -1),
          ('A/B Test Cover Hook Graphic', SubtaskPhase.post_prod, -1),
          ('Export PNG Sequence & SEO Alt Text', SubtaskPhase.post_prod, 0),
        ],
      FormatType.long_video => [
          ('Research Talking Points & Chapters', SubtaskPhase.pre_prod, -5),
          ('Studio Multi-Cam & Teleprompter Prep', SubtaskPhase.pre_prod, -4),
          ('Record Main Studio A-Roll', SubtaskPhase.prod, -3),
          ('Capture Product Macro B-Roll', SubtaskPhase.prod, -2),
          ('Timeline Assembly, J-Cuts & Audio Master', SubtaskPhase.post_prod, -1),
          ('Thumbnail Packaging & 4K Render', SubtaskPhase.post_prod, 0),
        ],
      FormatType.brand_deal => [
          ('Review Sponsor Brief & Talking Points', SubtaskPhase.pre_prod, -7),
          ('Script Brand Integration Hook', SubtaskPhase.pre_prod, -5),
          ('Submit Concept for Sponsor Sign-Off', SubtaskPhase.pre_prod, -4),
          ('Film Integrated Segment + Hero B-Roll', SubtaskPhase.prod, -3),
          ('Record Mandatory CTA & Link Callout', SubtaskPhase.prod, -2),
          ('Submit Rough Cut for Brand Approval', SubtaskPhase.post_prod, -1),
          ('Verify #ad Disclosure Tags & UTM Links', SubtaskPhase.post_prod, 0),
        ],
    };

    return [
      for (var i = 0; i < templates.length; i++)
        Subtask(
          id: i + 1,
          title: templates[i].$1,
          phase: templates[i].$2,
          relativeOffsetDays: templates[i].$3,
          isCompleted: i < completedCount,
          orderIndex: i,
        ),
    ];
  }

  /// Pure-Dart 32-bit FNV-1a hash for deterministic, cross-platform IDs.
  static int _fnv1a32(String input) {
    var hash = 0x811c9dc5;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }

  /// Generates a collision-safe, deterministic integer Post ID scoped to
  /// [userId] and [seedKey] so Supabase `public.posts.id` never collides across
  /// users or legacy `local_device` rows under strict RLS.
  ///
  /// When [draftyRange] is `true`, returns a 12-digit ID within Drafty's
  /// deterministic range (`100000000000`–`999999999999`) so `isPushedToDrafted`
  /// evaluates to `true`. Otherwise returns a 9-digit ID (`200000000`–`999999999`).
  static int deterministicDemoPostId(
    String userId,
    String seedKey, {
    bool draftyRange = false,
  }) {
    final h1 = _fnv1a32('$userId:$seedKey:a');
    if (draftyRange) {
      final h2 = _fnv1a32('$userId:$seedKey:b');
      final combined = (h1 * 100) + (h2 % 100);
      return 100000000000 + (combined % 900000000000);
    }
    return 200000000 + (h1 % 800000000);
  }

  /// Initial starter posts anchored around today (`DateTime.now()`, e.g. Dec 11, 2026)
  /// featuring tech review, mechanical & Hall-Effect keyboard, and peripheral creator content.
  ///
  /// Seeded ONLY for offline-only local testing and the designated demo owner account.
  /// When [userId] is provided, each post receives a collision-safe deterministic
  /// user-derived ID so Supabase `ON CONFLICT (id)` never collides across accounts.
  static List<Post> buildInitialPosts({String? userId}) {
    final today = initialSelectedDate;
    DateTime relativeDay(int offsetDays, int hour, int minute) {
      final d = today.add(Duration(days: offsetDays));
      return DateTime(d.year, d.month, d.day, hour, minute);
    }

    int postId(int localId, String seedKey, {bool draftyRange = false}) {
      if (userId == null || userId.isEmpty) return localId;
      return deterministicDemoPostId(
        userId,
        seedKey,
        draftyRange: draftyRange,
      );
    }

    return [
      // ── 1. PUBLISHED POST (Dec 8 / today - 3d) ────────────────────────────
      Post(
        id: postId(1, 'demo_lofree_vs_wooting'),
        title: 'Lofree Flow 84 vs. Wooting 80HE: Daily Typing & Gaming Split',
        platform: PlatformType.youtube,
        platforms: const [PlatformType.youtube],
        formatType: FormatType.long_video,
        scheduledAt: relativeDay(-3, 11, 0),
        displayTimeLabel: '11:00 AM',
        hookPreview:
            'Hook: "Why one keyboard can\'t win both low-profile typing and 0.1mm rapid trigger..."',
        status: PostStatus.published,
        progress: 1.0,
        quickChips: const ['Review', 'Comparison'],
        captionText:
            'After 30 days splitting my desk between the Lofree Flow 84 and Wooting 80HE, here is my honest verdict for work vs. competitive FPS.',
        hashtags: '#mechanicalkeyboards #wooting80he #lofreeflow #desksetup',
        externalAssetUrl:
            'https://drive.google.com/drive/folders/lofree-vs-wooting-final',
        subtaskItems:
            buildTemplateSubtasks(FormatType.long_video, completedCount: 6),
      ),

      // ── 2. READY TO PUBLISH (Dec 11 / Today — 12-digit Drafty-synced ID) ──
      Post(
        id: postId(104829104821, 'demo_iqunix_ev63', draftyRange: true),
        title: 'IQUNIX EV63 Hall-Effect Sound Test & Rapid Trigger Breakdown',
        platform: PlatformType.tiktok,
        platforms: const [PlatformType.tiktok],
        formatType: FormatType.short_form,
        scheduledAt: relativeDay(0, 16, 30),
        displayTimeLabel: '4:30 PM',
        hookPreview:
            'Hook: "Most magnetic keyboards sound hollow—listen to the EV63 stock..."',
        status: PostStatus.ready,
        progress: 1.0,
        quickChips: const ['Audio', 'Sound Test'],
        captionText:
            'Stock magnetic switches that actually sound marbly out of the box. Full rapid trigger actuation test + raw mic sound check!',
        hashtags: '#halleffect #keyboardasmr #iqunix #gaminggear',
        externalAssetUrl:
            'https://drive.google.com/drive/folders/iqunix-ev63-cut',
        subtaskItems:
            buildTemplateSubtasks(FormatType.short_form, completedCount: 8),
      ),

      // ── 3. EDITING IN PROGRESS (Dec 13 / today + 2d) ──────────────────────
      Post(
        id: postId(2, 'demo_krytox_tape_mod'),
        title: 'Krytox 205g0 + Tempest Tape Mod: 3-Minute Acoustic Upgrade',
        platform: PlatformType.instagram,
        platforms: const [PlatformType.instagram],
        formatType: FormatType.carousel,
        scheduledAt: relativeDay(2, 14, 0),
        displayTimeLabel: '2:00 PM',
        hookPreview:
            'Hook: "Two \$10 mods that transform any budget board into a thocky build..."',
        status: PostStatus.editing,
        progress: 4 / 6,
        quickChips: const ['B-Roll', 'Tutorial'],
        captionText:
            'Swipe through my exact 3-layer painter\'s tape + thin Krytox 205g0 stabilizer tuning workflow for deeper keyboard acoustics.',
        hashtags: '#customkeyboards #krytox205g0 #tapemod #keyboardmod',
        subtaskItems:
            buildTemplateSubtasks(FormatType.carousel, completedCount: 4),
      ),

      // ── 4. TO SHOOT (Dec 15 / today + 4d) ─────────────────────────────────
      Post(
        id: postId(3, 'demo_keychron_b0_max'),
        title: 'Keychron B0 Max Ultra-Slim Wireless Numpad: Worth \$40?',
        platform: PlatformType.youtube,
        platforms: const [PlatformType.youtube],
        formatType: FormatType.short_form,
        scheduledAt: relativeDay(4, 18, 0),
        displayTimeLabel: '6:00 PM',
        hookPreview:
            'Hook: "If you run a 65% board, this \$40 numpad might fix your workflow..."',
        status: PostStatus.to_shoot,
        progress: 0.25,
        quickChips: const ['Peripheral', 'Short'],
        captionText:
            'Testing the Keychron B0 Max wireless numpad alongside a 65% Hall-Effect board for editing shortcuts and spreadsheet work.',
        hashtags: '#keychron #deskaccessories #techreview #setup',
        subtaskItems: const [
          Subtask(
            id: 1,
            title: 'Hook & Script Breakdown',
            phase: SubtaskPhase.pre_prod,
            relativeOffsetDays: -3,
            isCompleted: true,
            orderIndex: 0,
          ),
          Subtask(
            id: 2,
            title: 'Lighting & Overhead Macro Setup',
            phase: SubtaskPhase.pre_prod,
            relativeOffsetDays: -2,
            isCompleted: false,
            orderIndex: 1,
          ),
          Subtask(
            id: 3,
            title: 'Film Typing & Keymap Demo B-Roll',
            phase: SubtaskPhase.prod,
            relativeOffsetDays: -1,
            isCompleted: false,
            orderIndex: 2,
          ),
          Subtask(
            id: 4,
            title: 'Sound Design, Captions & 4K Export',
            phase: SubtaskPhase.post_prod,
            relativeOffsetDays: 0,
            isCompleted: false,
            orderIndex: 3,
          ),
        ],
      ),

      // ── 5. SCHEDULED IDEA (Dec 18 / today + 7d) ───────────────────────────
      Post(
        id: postId(4, 'demo_budget_cables_keycaps'),
        title: 'Best Budget Coiled Cables & PBT Keycaps Under \$50',
        platform: PlatformType.tiktok,
        platforms: const [PlatformType.tiktok],
        formatType: FormatType.short_form,
        scheduledAt: relativeDay(7, 17, 0),
        displayTimeLabel: '5:00 PM',
        hookPreview:
            'Hook: "Stop spending \$90 on custom cables before checking these..."',
        status: PostStatus.idea,
        progress: 0.0,
        quickChips: const ['Budget', 'Gear'],
        captionText:
            'My top sub-\$50 double-shot PBT keycap sets and clean coiled USB-C cables for minimalist monochrome desks.',
        hashtags: '#keycaps #coiledcable #budgettech #desksetup',
        subtaskItems:
            buildTemplateSubtasks(FormatType.short_form, completedCount: 0),
      ),

      // ── 6. BACKLOG / UNSCHEDULED DRAFTS (2 Items) ─────────────────────────
      Post(
        id: postId(5, 'demo_madlions_vs_redragon'),
        title: 'Madlions MAD68HE vs. Redragon Nova Magnetic: Budget HE Shootout',
        platform: PlatformType.tiktok,
        platforms: const [PlatformType.tiktok],
        formatType: FormatType.short_form,
        isBacklog: true,
        status: PostStatus.to_shoot,
        backlogStageLabel: 'To Shoot',
        hookPreview:
            'Hook: "Can a \$45 Hall-Effect keyboard actually keep up with flagship rapid trigger?"',
        progress: 0.25,
        quickChips: const ['Budget HE', 'Comparison'],
        subtaskItems:
            buildTemplateSubtasks(FormatType.short_form, completedCount: 2),
      ),
      Post(
        id: postId(6, 'demo_minimalist_desk_tour'),
        title: '2026 Minimalist Desk Setup Tour & Cable Management Guide',
        platform: PlatformType.youtube,
        platforms: const [PlatformType.youtube],
        formatType: FormatType.long_video,
        isBacklog: true,
        status: PostStatus.idea,
        backlogStageLabel: 'Idea',
        hookPreview:
            'Hook: "Zero visible cables, monochrome peripherals, and my full 2026 creator rig..."',
        progress: 0.0,
        quickChips: const ['Desk Tour', 'Setup'],
        subtaskItems:
            buildTemplateSubtasks(FormatType.long_video, completedCount: 0),
      ),
    ];
  }

  /// Curated annual creator, cultural, tech, retail, and gaming milestones
  /// across all 12 months (IDs `101..128`).
  static const List<({
    int id,
    int month,
    int day,
    String title,
    String category,
    int leadDays,
    String description,
  })> _annualCreatorCalendar = [
    // January
    (
      id: 101,
      month: 1,
      day: 1,
      title: 'New Year Creator Reset & Systems',
      category: 'pop_culture',
      leadDays: 14,
      description:
          'High search demand for goal-setting frameworks, minimalist routines, and annual creator playbooks.',
    ),
    (
      id: 102,
      month: 1,
      day: 7,
      title: 'CES Tech & AI Hardware Week',
      category: 'tech',
      leadDays: 7,
      description:
          'Rapid reaction shorts, standout creator gadgets, and desk tech roundups from CES announcements.',
    ),
    (
      id: 103,
      month: 1,
      day: 18,
      title: 'Q1 Desk & Productivity Gear Refresh',
      category: 'retail',
      leadDays: 7,
      description:
          'New-year workspace upgrades, budget lighting kits, and workflow tool comparisons.',
    ),
    // February
    (
      id: 104,
      month: 2,
      day: 14,
      title: "Valentine's Day Creator Gift & Aesthetic Picks",
      category: 'retail',
      leadDays: 14,
      description:
          'Last-minute gift guides, cozy lighting aesthetics, and curated everyday carry picks.',
    ),
    (
      id: 105,
      month: 2,
      day: 20,
      title: 'Winter Indie Gaming & Steam Next Fest',
      category: 'gaming',
      leadDays: 7,
      description:
          'First-impression clips, hidden gem demos, and cozy desk gaming setups.',
    ),
    (
      id: 106,
      month: 2,
      day: 27,
      title: 'MWC Mobile Camera & Flagship Launch Wave',
      category: 'tech',
      leadDays: 7,
      description:
          'Mobile creator camera tests, low-light video comparisons, and compact audio gear.',
    ),
    // March
    (
      id: 107,
      month: 3,
      day: 10,
      title: 'Spring Studio Refresh & Declutter Tour',
      category: 'pop_culture',
      leadDays: 14,
      description:
          'Before-and-after studio resets, cable management hacks, and natural daylight setups.',
    ),
    (
      id: 108,
      month: 3,
      day: 18,
      title: 'GDC & Next-Gen Game Engine Showcase',
      category: 'gaming',
      leadDays: 7,
      description:
          'Visual breakdowns of new rendering tools, indie trailers, and creator commentary.',
    ),
    (
      id: 109,
      month: 3,
      day: 28,
      title: 'Q1 Creator Tech & Software Tier List',
      category: 'tech',
      leadDays: 7,
      description:
          'Honest Q1 winners and flops across editing apps, AI audio cleanup, and camera gear.',
    ),
    // April
    (
      id: 110,
      month: 4,
      day: 8,
      title: 'Spring Audio & Creator Accessory Drops',
      category: 'tech',
      leadDays: 7,
      description:
          'Hands-on wireless mic tests, pocket LED reviews, and travel tripod shootouts.',
    ),
    (
      id: 111,
      month: 4,
      day: 22,
      title: 'Earth Day Minimalist & Sustainable Kit',
      category: 'pop_culture',
      leadDays: 14,
      description:
          'Buy-it-for-life creator gear, digital minimalism, and long-term hardware spotlights.',
    ),
    (
      id: 112,
      month: 4,
      day: 29,
      title: 'Spring Flash Sale & Budget Creator Finds',
      category: 'retail',
      leadDays: 7,
      description:
          'High-converting under-\$50 studio upgrades and affiliate gear roundups.',
    ),
    // May
    (
      id: 113,
      month: 5,
      day: 12,
      title: 'Google I/O & AI Creator Tools Keynote',
      category: 'tech',
      leadDays: 7,
      description:
          'Real-world workflow tests of new AI video, audio, and scripting announcements.',
    ),
    (
      id: 114,
      month: 5,
      day: 22,
      title: 'Summer Travel & Pocket Filming Rig Guide',
      category: 'retail',
      leadDays: 14,
      description:
          'Compact one-bag filming kits, power banks, and mobile SSD backup workflows.',
    ),
    (
      id: 115,
      month: 5,
      day: 30,
      title: 'Summer Game Fest Hype & Predictions',
      category: 'gaming',
      leadDays: 7,
      description:
          'Trailer predictions, wishlist carousels, and creator watch-party prep.',
    ),
    // June
    (
      id: 116,
      month: 6,
      day: 6,
      title: '6.6 Mid-Year Mega Sale & Deal Picks',
      category: 'retail',
      leadDays: 7,
      description:
          'Curated mid-year discounts on mics, lenses, desk mats, and creator essentials.',
    ),
    (
      id: 117,
      month: 6,
      day: 9,
      title: 'WWDC & Apple Creator Ecosystem Keynote',
      category: 'tech',
      leadDays: 7,
      description:
          'First-look shorts on macOS/iOS creator features, Continuity Camera, and editing updates.',
    ),
    (
      id: 118,
      month: 6,
      day: 14,
      title: 'Summer Game Fest & Major Trailer Reactions',
      category: 'gaming',
      leadDays: 3,
      description:
          'Fast-turnaround breakdowns of headline reveals and indie standouts.',
    ),
    (
      id: 119,
      month: 6,
      day: 28,
      title: 'Mid-Year Creator Analytics & Hook Retro',
      category: 'pop_culture',
      leadDays: 14,
      description:
          'Transparent mid-year growth lessons, best hooks, and content strategy pivots.',
    ),
    // July
    (
      id: 120,
      month: 7,
      day: 14,
      title: 'Prime Day & Mid-Summer Creator Tech Deals',
      category: 'retail',
      leadDays: 14,
      description:
          'Buyer guides for microphones, capture cards, SSDs, and studio lighting discounts.',
    ),
    (
      id: 121,
      month: 7,
      day: 24,
      title: 'Mid-Year Everyday Carry & Tech Pouch Audit',
      category: 'tech',
      leadDays: 7,
      description:
          'Overhead flat-lay reels showcasing daily adapters, cables, and pocket gear.',
    ),
    // August
    (
      id: 122,
      month: 8,
      day: 10,
      title: 'Back-to-School & Student Desk Setup Wave',
      category: 'retail',
      leadDays: 14,
      description:
          'Peak search season for dorm/study desks, budget laptops, and note-taking apps.',
    ),
    (
      id: 123,
      month: 8,
      day: 21,
      title: 'Gamescom Global Gaming Showcase',
      category: 'gaming',
      leadDays: 7,
      description:
          'Opening Night Live reactions, handheld gaming tests, and fall release calendars.',
    ),
    // September
    (
      id: 124,
      month: 9,
      day: 10,
      title: 'Apple September iPhone & Pro Camera Keynote',
      category: 'tech',
      leadDays: 14,
      description:
          'Highest annual search spike for mobile video tests, ProRes workflows, and upgrade verdicts.',
    ),
    (
      id: 125,
      month: 9,
      day: 22,
      title: 'Fall Cozy Studio Lighting & Aesthetic Reset',
      category: 'pop_culture',
      leadDays: 7,
      description:
          'Warm tungsten lighting setups, autumn desk color palettes, and B-roll transitions.',
    ),
    // October
    (
      id: 126,
      month: 10,
      day: 15,
      title: 'Early Holiday Gift Guide Sourcing Window',
      category: 'retail',
      leadDays: 14,
      description:
          'Brands finalize Q4 sponsorships and early holiday gift list roundups.',
    ),
    (
      id: 127,
      month: 10,
      day: 24,
      title: 'Spooky & Moody Studio Lighting Transformation',
      category: 'pop_culture',
      leadDays: 7,
      description:
          'High engagement on themed RGB studio makeovers and cinematic color grades.',
    ),
    (
      id: 128,
      month: 10,
      day: 28,
      title: 'October Pro Laptop & Chipset Launch Wave',
      category: 'tech',
      leadDays: 7,
      description:
          '4K export benchmarks, editing timeline stress tests, and creator buyer advice.',
    ),
    // November
    (
      id: 129,
      month: 11,
      day: 11,
      title: '11.11 Mega Sale & Creator Gear Picks',
      category: 'retail',
      leadDays: 14,
      description:
          'Major regional e-commerce deals on cameras, lights, audio interfaces, and accessories.',
    ),
    (
      id: 130,
      month: 11,
      day: 18,
      title: 'The Game Awards Nominees & Hot Takes',
      category: 'gaming',
      leadDays: 7,
      description:
          'GOTY debates, creator tier lists, and community poll hooks.',
    ),
    (
      id: 131,
      month: 11,
      day: 27,
      title: 'Black Friday & Cyber Week Creator Deals',
      category: 'retail',
      leadDays: 14,
      description:
          'Audiences search for early buyer guides & deal roundups 2–3 weeks in advance.',
    ),
    // December
    (
      id: 132,
      month: 12,
      day: 12,
      title: 'Holiday Creator Gift Guide Under \$100',
      category: 'retail',
      leadDays: 3,
      description:
          'Peak last-minute gift searches for practical creator accessories and desk tech.',
    ),
    (
      id: 133,
      month: 12,
      day: 14,
      title: 'The Game Awards Live Recap & Top Trailers',
      category: 'gaming',
      leadDays: 3,
      description:
          'Quick-turnaround reaction shorts covering winners and surprise announcements.',
    ),
    (
      id: 134,
      month: 12,
      day: 20,
      title: 'Year-End Tech Awards & Best Gear of the Year',
      category: 'tech',
      leadDays: 7,
      description:
          'Flagship year-in-review carousels and favorite camera/audio/desk picks.',
    ),
    (
      id: 135,
      month: 12,
      day: 29,
      title: 'Year-End Creator Recap & Next-Year Playbook',
      category: 'pop_culture',
      leadDays: 14,
      description:
          'High-retention storytelling format reflecting on wins, flops, and next-year goals.',
    ),
  ];

  /// Returns `true` if [id] belongs to the curated rolling annual creator calendar.
  static bool isCuratedRadarSeedId(int id) => id >= 101 && id <= 199;

  /// Builds the rolling 45-day window of curated annual creator milestones
  /// anchored to the next upcoming occurrence relative to [referenceDate]
  /// (defaults to local today), excluding any [dismissedIds].
  static List<RadarEvent> buildInitialRadarEvents({
    DateTime? referenceDate,
    Set<int> dismissedIds = const {},
    int rollingWindowDays = 45,
  }) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final upcoming = <RadarEvent>[];
    for (final entry in _annualCreatorCalendar) {
      if (dismissedIds.contains(entry.id)) continue;

      final maxDayThisYear = DateTime(today.year, entry.month + 1, 0).day;
      var target = DateTime(
        today.year,
        entry.month,
        entry.day.clamp(1, maxDayThisYear),
      );
      if (target.isBefore(today)) {
        final maxDayNextYear =
            DateTime(today.year + 1, entry.month + 1, 0).day;
        target = DateTime(
          today.year + 1,
          entry.month,
          entry.day.clamp(1, maxDayNextYear),
        );
      }

      final daysUntil = target.difference(today).inDays;
      if (daysUntil >= 0 && daysUntil <= rollingWindowDays) {
        final event = RadarEvent(
          id: entry.id,
          title: entry.title,
          date: target,
          category: entry.category,
          defaultLeadDays: entry.leadDays,
          description: entry.description,
        );
        upcoming.add(
          event.copyWith(
            countdownLabel: event.dynamicCountdownLabel(from: today),
          ),
        );
      }
    }

    upcoming.sort((a, b) => a.date.compareTo(b.date));
    return upcoming;
  }

  /// Initial Milestone Stickers anchored around today (`today`, `+4d`, `+7d` ->
  /// Dec 11, Dec 15, Dec 18) for CAL-04.
  static Map<String, MilestoneStickerType> buildInitialMilestoneStickers() {
    final today = initialSelectedDate;
    return {
      _formatDateKey(today): MilestoneStickerType.brandDeal,
      _formatDateKey(today.add(const Duration(days: 4))):
          MilestoneStickerType.series,
      _formatDateKey(today.add(const Duration(days: 7))):
          MilestoneStickerType.trendJack,
    };
  }
}
