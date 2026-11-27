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

  /// Returns a valid [DateTime] in [year]/[month], clamping [day] to the last
  /// day of that month (e.g. Feb 28/29) so dates never spill into next month.
  static DateTime _monthDay(
    int year,
    int month,
    int day, [
    int hour = 12,
    int minute = 0,
  ]) {
    final maxDay = DateTime(year, month + 1, 0).day;
    final clampedDay = day.clamp(1, maxDay);
    return DateTime(year, month, clampedDay, hour, minute);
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

  /// Initial seeded posts anchored to the current month & today + Unscheduled Backlog.
  ///
  /// Pipeline breakdown for the current month:
  /// - 14 Scheduled (in-progress: idea / to_shoot / editing)
  /// - 4 Ready (100% pre-post complete, ready for Publish Bridge)
  /// - 2 Published (completed native publishing)
  /// - 4 Unscheduled Backlog ideas
  static List<Post> buildInitialPosts() {
    var nextId = 1;
    final today = initialSelectedDate;
    final y = today.year;
    final m = today.month;

    /// Returns a day in the current month that never collides with [today.day]
    /// so today cleanly displays the 2 primary focus-day posts.
    DateTime otherDay(int preferredDay, int hour, int minute) {
      final maxDay = DateTime(y, m + 1, 0).day;
      var day = preferredDay.clamp(1, maxDay);
      if (day == today.day) {
        day = day < maxDay ? day + 1 : day - 1;
      }
      return _monthDay(y, m, day, hour, minute);
    }

    return [
      // ── FOCUS DAY: Today (2 Posts on Screen 1) ───────────────────────────
      Post(
        id: nextId++,
        title: 'Desk Setup Tour: Minimalist 2027 Workspace',
        platform: PlatformType.tiktok,
        platforms: const [PlatformType.tiktok, PlatformType.instagram],
        formatType: FormatType.short_form,
        scheduledAt: DateTime(y, m, today.day, 16, 30),
        displayTimeLabel: '4:30 PM',
        hookPreview: 'Hook: "The single cable solution that saved my productivity..."',
        status: PostStatus.editing,
        progress: 0.65,
        quickChips: const ['Audio', 'B-Roll'],
        captionText:
            'Clean lines, zero cables. My ultimate solo creator desk setup for 2027. Gear breakdown in bio ⚡',
        hashtags: '#setup #creator #desksetup #minimalism',
        externalAssetUrl: 'https://drive.google.com/drive/folders/desk-setup-cut-final',
        subtaskItems: buildTemplateSubtasks(FormatType.short_form, completedCount: 6),
      ),
      Post(
        id: nextId++,
        title: 'Top 5 AI Audio Tools for Mobile Creators',
        platform: PlatformType.youtube,
        platforms: const [PlatformType.youtube],
        formatType: FormatType.short_form,
        scheduledAt: DateTime(y, m, today.day, 10, 0),
        displayTimeLabel: '10:00 AM',
        hookPreview: 'Hook: "Stop recording voiceovers in your closet, try these..."',
        status: PostStatus.ready,
        progress: 1.0,
        quickChips: const [],
        captionText:
            'Stop recording voiceovers in your closet! Here are the 5 best mobile audio cleanup tools for solo creators.',
        hashtags: '#youtubeshorts #creatorgear #audiotips #mobilecreator',
        externalAssetUrl: 'https://drive.google.com/drive/folders/audio-tools-short',
        subtaskItems: buildTemplateSubtasks(FormatType.short_form, completedCount: 8),
      ),

      // ── PUBLISHED POSTS IN CURRENT MONTH (Count = 2) ─────────────────────
      Post(
        id: nextId++,
        title: 'Monthly Creator Reset & Content Batching Routine',
        platform: PlatformType.tiktok,
        platforms: const [PlatformType.tiktok],
        formatType: FormatType.short_form,
        scheduledAt: otherDay(1, 11, 0),
        displayTimeLabel: '11:00 AM',
        hookPreview: 'Hook: "How I film 20 videos in one afternoon..."',
        status: PostStatus.published,
        progress: 1.0,
        subtaskItems: buildTemplateSubtasks(FormatType.short_form, completedCount: 4),
      ),
      Post(
        id: nextId++,
        title: 'Why I Switched to Local-First Planning Tools',
        platform: PlatformType.youtube,
        platforms: const [PlatformType.youtube],
        formatType: FormatType.short_form,
        scheduledAt: otherDay(2, 15, 0),
        displayTimeLabel: '3:00 PM',
        hookPreview: 'Hook: "Cloud bloat was killing my creative flow..."',
        status: PostStatus.published,
        progress: 1.0,
        subtaskItems: buildTemplateSubtasks(FormatType.short_form, completedCount: 4),
      ),

      // ── ADDITIONAL READY POSTS IN CURRENT MONTH (3 + 1 today = 4) ────────
      Post(
        id: nextId++,
        title: 'Sunday Color Grading Breakdown: Warm Editorial Look',
        platform: PlatformType.instagram,
        platforms: const [PlatformType.instagram],
        formatType: FormatType.carousel,
        scheduledAt: otherDay(4, 13, 0),
        displayTimeLabel: '1:00 PM',
        hookPreview: 'Hook: "Get that 35mm print warmth on mobile..."',
        status: PostStatus.ready,
        progress: 1.0,
        subtaskItems: buildTemplateSubtasks(FormatType.carousel, completedCount: 4),
      ),
      Post(
        id: nextId++,
        title: 'Pocket Lighting Setup Under \$50',
        platform: PlatformType.youtube,
        platforms: const [PlatformType.youtube, PlatformType.tiktok],
        formatType: FormatType.short_form,
        scheduledAt: otherDay(6, 17, 0),
        displayTimeLabel: '5:00 PM',
        hookPreview: 'Hook: "Never shoot with overhead room lighting again..."',
        status: PostStatus.ready,
        progress: 1.0,
        subtaskItems: buildTemplateSubtasks(FormatType.short_form, completedCount: 4),
      ),
      Post(
        id: nextId++,
        title: '5 Typography Rules for High-Retention Carousels',
        platform: PlatformType.instagram,
        platforms: const [PlatformType.instagram],
        formatType: FormatType.carousel,
        scheduledAt: otherDay(8, 12, 30),
        displayTimeLabel: '12:30 PM',
        hookPreview: 'Hook: "Why people swipe past your first slide..."',
        status: PostStatus.ready,
        progress: 1.0,
        subtaskItems: buildTemplateSubtasks(FormatType.carousel, completedCount: 4),
      ),

      // ── SCHEDULED / IN-PROGRESS POSTS IN CURRENT MONTH (13 + 1 today = 14)
      Post(
        id: nextId++,
        title: 'Morning B-Roll Prompt List for Solo Filmmakers',
        platform: PlatformType.tiktok,
        platforms: const [PlatformType.tiktok],
        formatType: FormatType.short_form,
        scheduledAt: otherDay(10, 14, 0),
        displayTimeLabel: '2:00 PM',
        hookPreview: 'Hook: "3 angles that make mundane mornings cinematic..."',
        status: PostStatus.editing,
        progress: 0.75,
        quickChips: const ['B-Roll'],
        subtaskItems: buildTemplateSubtasks(FormatType.short_form, completedCount: 3),
      ),
      Post(
        id: nextId++,
        title: 'Mirrorless vs Phone Camera Blind Test',
        platform: PlatformType.youtube,
        platforms: const [PlatformType.youtube],
        formatType: FormatType.long_video,
        scheduledAt: otherDay(13, 18, 0),
        displayTimeLabel: '6:00 PM',
        hookPreview: 'Hook: "Can you actually spot the \$3,000 sensor?"',
        status: PostStatus.editing,
        progress: 0.50,
        quickChips: const ['Audio'],
        subtaskItems: buildTemplateSubtasks(FormatType.long_video, completedCount: 2),
      ),
      Post(
        id: nextId++,
        title: 'Mid-Month Analytics Retro & Hook Audit',
        platform: PlatformType.instagram,
        platforms: const [PlatformType.instagram, PlatformType.tiktok],
        formatType: FormatType.carousel,
        scheduledAt: otherDay(15, 16, 0),
        displayTimeLabel: '4:00 PM',
        hookPreview: 'Hook: "What 100k views taught me about pacing..."',
        status: PostStatus.editing,
        progress: 0.50,
        subtaskItems: buildTemplateSubtasks(FormatType.carousel, completedCount: 2),
      ),
      Post(
        id: nextId++,
        title: 'Weekend Editing Workflow: Keyboard Shortcuts',
        platform: PlatformType.tiktok,
        platforms: const [PlatformType.tiktok],
        formatType: FormatType.short_form,
        scheduledAt: otherDay(17, 15, 30),
        displayTimeLabel: '3:30 PM',
        hookPreview: 'Hook: "Cut your rough-cut time in half..."',
        status: PostStatus.editing,
        progress: 0.50,
        subtaskItems: buildTemplateSubtasks(FormatType.short_form, completedCount: 2),
      ),
      Post(
        id: nextId++,
        title: 'Tech Event Reactions & Creator Takeaways',
        platform: PlatformType.youtube,
        platforms: const [PlatformType.youtube],
        formatType: FormatType.brand_deal,
        scheduledAt: otherDay(19, 17, 0),
        displayTimeLabel: '5:00 PM',
        hookPreview: 'Hook: "Everything announced today in 60 seconds..."',
        status: PostStatus.to_shoot,
        progress: 0.25,
        subtaskItems: buildTemplateSubtasks(FormatType.brand_deal, completedCount: 1),
      ),
      Post(
        id: nextId++,
        title: '3 Microphone Placement Mistakes to Avoid',
        platform: PlatformType.youtube,
        platforms: const [PlatformType.youtube],
        formatType: FormatType.short_form,
        scheduledAt: otherDay(20, 11, 30),
        displayTimeLabel: '11:30 AM',
        hookPreview: 'Hook: "Your lav mic sounds muffled because of this..."',
        status: PostStatus.to_shoot,
        progress: 0.25,
        quickChips: const ['Audio'],
        subtaskItems: buildTemplateSubtasks(FormatType.short_form, completedCount: 1),
      ),
      Post(
        id: nextId++,
        title: 'Behind the Scenes: How I Storyboard on Paper',
        platform: PlatformType.instagram,
        platforms: const [PlatformType.instagram],
        formatType: FormatType.carousel,
        scheduledAt: otherDay(22, 14, 0),
        displayTimeLabel: '2:00 PM',
        hookPreview: 'Hook: "Analog notebooks still beat complex apps..."',
        status: PostStatus.editing,
        progress: 0.65,
        subtaskItems: buildTemplateSubtasks(FormatType.carousel, completedCount: 2),
      ),
      Post(
        id: nextId++,
        title: 'Creator Economy Playbook (LinkedIn Deep Dive)',
        platform: PlatformType.linkedin,
        platforms: const [PlatformType.linkedin],
        formatType: FormatType.carousel,
        scheduledAt: otherDay(6, 9, 0),
        displayTimeLabel: '9:00 AM',
        hookPreview: 'Hook: "Why solo creators are out-executing agencies..."',
        status: PostStatus.to_shoot,
        progress: 0.35,
        subtaskItems: buildTemplateSubtasks(FormatType.carousel, completedCount: 1),
      ),
      Post(
        id: nextId++,
        title: 'Sunday Reset: Cleaning & Archiving SSD Drives',
        platform: PlatformType.instagram,
        platforms: const [PlatformType.instagram],
        formatType: FormatType.short_form,
        scheduledAt: otherDay(25, 16, 0),
        displayTimeLabel: '4:00 PM',
        hookPreview: 'Hook: "How I organize 4TB of raw footage without cloud fees..."',
        status: PostStatus.to_shoot,
        progress: 0.25,
        subtaskItems: buildTemplateSubtasks(FormatType.short_form, completedCount: 1),
      ),
      Post(
        id: nextId++,
        title: 'My Favorite Tactile Stationery for Scripting',
        platform: PlatformType.tiktok,
        platforms: const [PlatformType.tiktok],
        formatType: FormatType.short_form,
        scheduledAt: otherDay(27, 13, 30),
        displayTimeLabel: '1:30 PM',
        hookPreview: 'Hook: "Japanese paper stock that makes writing effortless..."',
        status: PostStatus.to_shoot,
        progress: 0.25,
        subtaskItems: buildTemplateSubtasks(FormatType.short_form, completedCount: 1),
      ),
      Post(
        id: nextId++,
        title: 'Gift Guide Prep: Creator Tech Under \$100',
        platform: PlatformType.tiktok,
        platforms: const [PlatformType.tiktok],
        formatType: FormatType.brand_deal,
        scheduledAt: otherDay(28, 17, 30),
        displayTimeLabel: '5:30 PM',
        hookPreview: 'Hook: "Early creator picks I actually use daily..."',
        status: PostStatus.idea,
        progress: 0.15,
        subtaskItems: buildTemplateSubtasks(FormatType.brand_deal, completedCount: 0),
      ),
      Post(
        id: nextId++,
        title: 'Monthly Recap: Best Performing Hooks & Flops',
        platform: PlatformType.instagram,
        platforms: const [PlatformType.instagram],
        formatType: FormatType.carousel,
        scheduledAt: otherDay(29, 12, 0),
        displayTimeLabel: '12:00 PM',
        hookPreview: 'Hook: "3 hooks that flopped and 2 that went viral..."',
        status: PostStatus.idea,
        progress: 0.10,
        subtaskItems: buildTemplateSubtasks(FormatType.carousel, completedCount: 0),
      ),
      Post(
        id: nextId++,
        title: 'Next Month Content Sprint Kickoff Trailer',
        platform: PlatformType.youtube,
        platforms: const [PlatformType.youtube],
        formatType: FormatType.short_form,
        scheduledAt: otherDay(30, 18, 0),
        displayTimeLabel: '6:00 PM',
        hookPreview: 'Hook: "30 days of daily shorts starts Sunday..."',
        status: PostStatus.idea,
        progress: 0.10,
        subtaskItems: buildTemplateSubtasks(FormatType.short_form, completedCount: 0),
      ),

      // ── UNSCHEDULED BACKLOG STAGING TRAY (4 Ideas on Screen 1) ───────────
      Post(
        id: nextId++,
        title: 'Camera Rig Breakdown',
        platform: PlatformType.tiktok,
        platforms: const [PlatformType.tiktok],
        formatType: FormatType.short_form,
        isBacklog: true,
        status: PostStatus.to_shoot,
        backlogStageLabel: 'Scripted',
        hookPreview: 'Hook: "The cage-free handheld rig I take everywhere..."',
        progress: 0.30,
        quickChips: const ['B-Roll'],
        subtaskItems: buildTemplateSubtasks(FormatType.short_form, completedCount: 1),
      ),
      Post(
        id: nextId++,
        title: 'Sponsor: Notion vs Obsidian',
        platform: PlatformType.youtube,
        platforms: const [PlatformType.youtube],
        formatType: FormatType.brand_deal,
        isBacklog: true,
        status: PostStatus.idea,
        backlogStageLabel: 'Drafting',
        hookPreview: 'Hook: "After 1,000 notes in both, here is the truth..."',
        progress: 0.25,
        quickChips: const ['Audio'],
        subtaskItems: buildTemplateSubtasks(FormatType.brand_deal, completedCount: 1),
      ),
      Post(
        id: nextId++,
        title: 'Creator Burnout Reality Check',
        platform: PlatformType.linkedin,
        platforms: const [PlatformType.linkedin, PlatformType.instagram],
        formatType: FormatType.carousel,
        isBacklog: true,
        status: PostStatus.idea,
        backlogStageLabel: 'Idea',
        hookPreview: 'Hook: "Why posting 3x a day without a system breaks you..."',
        progress: 0.0,
        subtaskItems: buildTemplateSubtasks(FormatType.carousel, completedCount: 0),
      ),
      Post(
        id: nextId++,
        title: 'Minimalist EDC Tech Pouch 2027',
        platform: PlatformType.instagram,
        platforms: const [PlatformType.instagram],
        formatType: FormatType.short_form,
        isBacklog: true,
        status: PostStatus.idea,
        backlogStageLabel: 'Idea',
        hookPreview: 'Hook: "Every adapter and SSD in my everyday carry..."',
        progress: 0.0,
        subtaskItems: buildTemplateSubtasks(FormatType.short_form, completedCount: 0),
      ),
    ];
  }

  /// Initial pre-seeded Holiday & Trend Radar events anchored relative to today.
  static List<RadarEvent> buildInitialRadarEvents() {
    final today = initialSelectedDate;
    return [
      RadarEvent(
        id: 1,
        title: 'Apple Winter M6 Studio & Vision Pro 2 Keynote',
        date: today.add(const Duration(days: 14)),
        category: 'tech',
        defaultLeadDays: 14,
        countdownLabel: 'In 2 weeks',
        description:
            'Predicted high search volume for creator accessories, USB-C peripherals, and comparison carousels.',
      ),
      RadarEvent(
        id: 2,
        title: 'Black Friday & Cyber Week Creator Gear Sales',
        date: today.add(const Duration(days: 21)),
        category: 'retail',
        defaultLeadDays: 21,
        countdownLabel: 'In 3 weeks',
        description:
            'Audiences search for early buyer guides & deal roundups 2-3 weeks in advance.',
      ),
      RadarEvent(
        id: 3,
        title: 'Halloween Spooky Studio Transformation',
        date: today.add(const Duration(days: 7)),
        category: 'pop_culture',
        defaultLeadDays: 7,
        countdownLabel: 'In 7 days',
        description:
            'High engagement on set redesigns, themed lighting palettes, and seasonal props.',
      ),
      RadarEvent(
        id: 4,
        title: '72-Hour Flash Audio Plugin Drop & Review',
        date: today.add(const Duration(days: 3)),
        category: 'tech',
        defaultLeadDays: 3,
        countdownLabel: 'In 3 days',
        description:
            'Quick turnaround reaction short & before/after vocal chain test.',
      ),
    ];
  }

  /// Initial pre-seeded Calendar Milestone Stickers anchored to the current month (CAL-04).
  static Map<String, MilestoneStickerType> buildInitialMilestoneStickers() {
    final today = initialSelectedDate;
    final y = today.year;
    final m = today.month;
    final maxDay = DateTime(y, m + 1, 0).day;

    DateTime nonToday(int preferred) {
      var d = preferred.clamp(1, maxDay);
      if (d == today.day) {
        d = d < maxDay ? d + 1 : d - 1;
      }
      return DateTime(y, m, d);
    }

    return {
      _formatDateKey(nonToday(12)): MilestoneStickerType.trendJack,
      _formatDateKey(nonToday(20)): MilestoneStickerType.series,
      _formatDateKey(nonToday(26)): MilestoneStickerType.collab,
    };
  }
}
