import 'dart:io';
import 'package:drafted/data/local/local_database.dart';
import 'package:drafted/data/models/post.dart';
import 'package:drafted/data/seeds/database_seeder.dart';
import 'package:drafted/features/auth/auth_gate.dart';
import 'package:drafted/presentation/controllers/calendar_controller.dart';
import 'package:drafted/presentation/screens/calendar_screen.dart';
import 'package:drafted/presentation/screens/post_detail_drawer.dart';
import 'package:drafted/presentation/screens/publish_bridge_screen.dart';
import 'package:drafted/presentation/widgets/backlog_section.dart';
import 'package:drafted/presentation/widgets/floating_bottom_dock.dart';
import 'package:drafted/widgets/drafted_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  test(
      'Drafty synced post JSON deserializes cleanly even with const [] subtasks and UTC offset',
      () {
    final draftySyncedRow = <String, dynamic>{
      'id': '336988778104',
      'user_id': '12345678-1234-5678-1234-567812345678',
      'title': '10 Facts About Life',
      'platform': 'instagram',
      'platforms': ['instagram', 'tiktok'],
      'format_type': 'short_form',
      'scheduled_at': '2026-11-30T18:00:00+00:00',
      'is_backlog': false,
      'status': 'to_shoot',
      'display_time_label': '6:00 PM',
      'hook_preview':
          'Hook: "Did you know these 10 surprising facts about life?"',
      'progress': 0.25,
      'quick_chips': ['Educational', 'Inspiring'],
      'caption_text':
          'Life is a journey, not a destination.\n\nFollow for more!',
      'hashtags': '#life #facts #mindset',
      'is_pushed_to_drafted': true,
    };

    // Pass unmodifiable `const []` to guard against UnsupportedError on sort.
    final post = Post.fromJson(draftySyncedRow, overrideSubtasks: const []);
    expect(post.id, 336988778104);
    expect(post.isPushedToDrafted, isTrue);
    expect(post.title, '10 Facts About Life');
    expect(post.platform, PlatformType.instagram);
    expect(post.platforms, [PlatformType.instagram, PlatformType.tiktok]);
    expect(post.formatType, FormatType.short_form);
    expect(post.status, PostStatus.to_shoot);
    expect(post.isBacklog, isFalse);
    expect(post.displayTimeLabel, '6:00 PM');
    expect(
      post.hookPreview,
      'Hook: "Did you know these 10 surprising facts about life?"',
    );
    expect(post.captionText, contains('Life is a journey'));
    expect(post.hashtags, '#life #facts #mindset');
    expect(post.scheduledAt, isNotNull);
    expect(post.scheduledAt!.isUtc, isFalse);
    expect(post.scheduledAt!.year, 2026);
    expect(post.scheduledAt!.month, 11);
    expect(post.scheduledAt!.day, 30);
    expect(post.scheduledAt!.hour, 18);
  });

  test('clearLocalCacheAndReset wipes in-memory posts and deletes disk cache',
      () async {
    final tempDir =
        await Directory.systemTemp.createTemp('drafted_signout_test_');
    try {
      await DraftedRepository.instance.initialize(
        overrideDirectory: tempDir,
        forceReload: true,
        enableSupabase: false,
      );
      expect(DraftedRepository.instance.getAllPosts(), isNotEmpty);

      final cacheFile =
          File('${tempDir.path}${Platform.pathSeparator}drafted_cache.json');
      expect(cacheFile.existsSync(), isTrue);

      await DraftedRepository.instance.clearLocalCacheAndReset();
      expect(DraftedRepository.instance.getAllPosts(), isEmpty);
      expect(cacheFile.existsSync(), isFalse);
    } finally {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    }
  });

  test(
      'Hydrating a Drafty-synced post reactively updates PostsController, SelectedDatePosts, and PipelineSummary',
      () async {
    final tempDir =
        await Directory.systemTemp.createTemp('drafted_reactive_handoff_');
    final container = ProviderContainer();
    try {
      await DraftedRepository.instance.initialize(
        overrideDirectory: tempDir,
        forceReload: true,
        enableSupabase: false,
      );

      // Keep providers actively subscribed (as the Flutter UI does).
      final postsSub = container.listen(postsControllerProvider, (_, __) {});
      final selectedSub =
          container.listen(selectedDatePostsProvider, (_, __) {});
      final summarySub = container.listen(pipelineSummaryProvider, (_, __) {});

      // Point Calendar to a guaranteed future month with zero seeded posts.
      final now = DateTime.now();
      final futureDate = DateTime(now.year, now.month + 2, 1);
      final futureIso =
          '${futureDate.year.toString().padLeft(4, '0')}-${futureDate.month.toString().padLeft(2, '0')}-01T10:30:00+00:00';

      container
          .read(focusedMonthProvider.notifier)
          .setFocusedMonth(futureDate);
      container
          .read(selectedDateProvider.notifier)
          .selectDate(futureDate);

      expect(container.read(selectedDatePostsProvider), isEmpty);
      expect(container.read(pipelineSummaryProvider).scheduled, 0);

      // Simulate Supabase returning a Drafty-synced post for futureDate.
      await DraftedRepository.instance.hydrateRemotePosts([
        {
          'id': '336988778104',
          'user_id': '12345678-1234-5678-1234-567812345678',
          'title': 'The Impact of Coffee on Your Life',
          'platform': 'instagram',
          'platforms': ['instagram', 'tiktok'],
          'format_type': 'short_form',
          'scheduled_at': futureIso,
          'is_backlog': false,
          'status': 'to_shoot',
          'display_time_label': '10:30 AM',
          'hook_preview':
              'Hook: "Is coffee your daily fuel or your guilty pleasure?"',
          'progress': 0.0,
          'quick_chips': ['Lifestyle'],
        },
      ]);

      // Allow the broadcast stream microtask to propagate to Riverpod.
      await Future<void>.delayed(Duration.zero);

      final allPosts = container.read(postsControllerProvider);
      expect(allPosts.length, 1);
      expect(allPosts.first.id, 336988778104);
      expect(allPosts.first.title, 'The Impact of Coffee on Your Life');

      final futureDayPosts = container.read(selectedDatePostsProvider);
      expect(futureDayPosts.length, 1);
      expect(futureDayPosts.first.title, 'The Impact of Coffee on Your Life');

      final summary = container.read(pipelineSummaryProvider);
      expect(summary.scheduled, 1);
      expect(summary.ready, 0);
      expect(summary.published, 0);

      final dots =
          container.read(calendarDayPlatformDotsProvider(futureDate));
      expect(dots, [PlatformType.instagram, PlatformType.tiktok]);

      postsSub.close();
      selectedSub.close();
      summarySub.close();
    } finally {
      container.dispose();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    }
  });

  testWidgets(
      'PublishBridgeScreen renders DraftedPixelLogo in Drafty handoff banner and empty queue state',
      (WidgetTester tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final tempDir =
        Directory.systemTemp.createTempSync('drafted_logo_bridge_test_');
    addTearDown(() {
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    await tester.runAsync(() async {
      await DraftedRepository.instance.initialize(
        overrideDirectory: tempDir,
        forceReload: true,
        enableSupabase: false,
      );
      await DraftedRepository.instance.hydrateRemotePosts([
        {
          'id': '9001',
          'title': 'Drafty Synced Ready Short',
          'platform': 'tiktok',
          'platforms': ['tiktok'],
          'format_type': 'short_form',
          'scheduled_at': '2026-12-01T14:00:00+00:00',
          'is_backlog': false,
          'status': 'ready',
          'progress': 1.0,
          'is_pushed_to_drafted': true,
        },
      ]);
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: PublishBridgeScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Simplified readiness banner renders without Drafty sync strip or bolt icon.
    expect(find.text('T-MINUS 0 • READY'), findsOneWidget);
    expect(find.text('DRAFTY SYNC'), findsNothing);
    expect(find.byIcon(Icons.bolt_rounded), findsNothing);

    // Delete the ready post synchronously to verify empty Publish Queue displays DraftedPixelLogo(size: 48.0).
    ProviderScope.containerOf(
      tester.element(find.byType(PublishBridgeScreen)),
    ).read(postsControllerProvider.notifier).deletePost(9001);
    await tester.pumpAndSettle();

    expect(find.text('Publish Queue Clear'), findsOneWidget);
    final emptyLogo =
        tester.widget<DraftedPixelLogo>(find.byType(DraftedPixelLogo));
    expect(emptyLogo.size, 48.0);
  });

  testWidgets(
      'Null-scheduled Drafty post surfaces in Backlog Staging and populates preset subtasks on open while preserving progress 0.25',
      (WidgetTester tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final tempDir =
        Directory.systemTemp.createTempSync('drafted_null_schedule_test_');
    addTearDown(() {
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    await tester.runAsync(() async {
      await DraftedRepository.instance.initialize(
        overrideDirectory: tempDir,
        forceReload: true,
        enableSupabase: false,
      );
      await DraftedRepository.instance.hydrateRemotePosts([
        {
          'id': '445566778899',
          'title': 'Unscheduled Drafty Carousel Idea',
          'platform': 'instagram',
          'platforms': ['instagram'],
          'format_type': 'carousel',
          'scheduled_at': null,
          'display_time_label': null,
          'is_backlog': false,
          'status': 'to_shoot',
          'hook_preview': 'Hook: "Three framing rules nobody teaches"',
          'progress': 0.25,
          'quick_chips': ['Educational', 'Direct'],
          'caption_text': 'Save this carousel for your next shoot.\n\nComment LINK!',
          'hashtags': '#creator #carousel',
        },
      ]);
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: PostDetailDrawer(postId: 445566778899),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PostDetailDrawer)),
    );

    // 1. Null-scheduled Drafty post (is_backlog == false, scheduled_at == null)
    //    must still be reachable in backlogPostsProvider.
    final backlog = container.read(backlogPostsProvider);
    expect(backlog.any((p) => p.id == 445566778899), isTrue);

    // 2. Opening PostDetailDrawer auto-populates carousel preset subtasks
    //    without overwriting status ('to_shoot') or progress (0.25).
    final post = container
        .read(postsControllerProvider)
        .firstWhere((p) => p.id == 445566778899);
    expect(post.subtaskItems, isNotEmpty);
    expect(post.status, PostStatus.to_shoot);
    expect(post.progress, 0.25);
    expect(find.text('25%'), findsOneWidget);
  });

  testWidgets(
      'DraftedAuthGate triggers foreground sync on AppLifecycleState.resumed',
      (WidgetTester tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final tempDir =
        Directory.systemTemp.createTempSync('drafted_resume_sync_test_');
    addTearDown(() {
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    await tester.runAsync(() async {
      await DraftedRepository.instance.initialize(
        overrideDirectory: tempDir,
        forceReload: true,
        enableSupabase: false,
      );
      // Add 2 extra backlog posts so there are 4 total (> 3 threshold)
      DraftedRepository.instance.savePost(
        Post(
          id: 901,
          title: 'Extra Backlog Idea 3',
          platform: PlatformType.tiktok,
          formatType: FormatType.short_form,
          isBacklog: true,
        ),
      );
      DraftedRepository.instance.savePost(
        Post(
          id: 902,
          title: 'Minimalist EDC Tech Pouch 2027',
          platform: PlatformType.instagram,
          formatType: FormatType.short_form,
          isBacklog: true,
        ),
      );
    });

    var resumeSyncCount = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: DraftedAuthGate(
            onResumedSync: () async {
              resumeSyncCount++;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(resumeSyncCount, 0);

    // Simulate returning to Drafted after tapping "View in Drafted ->" in Drafty.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(resumeSyncCount, 1);
  });

  test(
      '12-digit Drafty post ID sets isPushedToDrafted automatically and omits is_pushed_to_drafted from Supabase upsert JSON',
      () {
    final post = Post.fromJson(const {
      'id': '336988778104',
      'title': 'Drafty Real Schema Row',
      'platform': 'tiktok',
      'platforms': ['tiktok'],
      'format_type': 'short_form',
      'status': 'ready',
      'progress': 1.0,
    });

    expect(post.isPushedToDrafted, isTrue);

    // Supabase upsert JSON (includeSubtasks: false) must NEVER include
    // `is_pushed_to_drafted` (which lives on Drafty's `content_containers`).
    final remoteJson = post.toJson(userId: 'user-1', includeSubtasks: false);
    expect(remoteJson.containsKey('is_pushed_to_drafted'), isFalse);

    // Local JSON cache (includeSubtasks: true) retains it.
    final localJson = post.toJson(includeSubtasks: true);
    expect(localJson['is_pushed_to_drafted'], isTrue);
  });

  testWidgets(
      'FloatingBottomDock Publish badge counts ready posts across all months',
      (WidgetTester tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final tempDir =
        Directory.systemTemp.createTempSync('drafted_cross_month_badge_');
    addTearDown(() {
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    await tester.runAsync(() async {
      await DraftedRepository.instance.initialize(
        overrideDirectory: tempDir,
        forceReload: true,
        enableSupabase: false,
      );
      // Add 2 extra backlog posts so there are 4 total (> 3 threshold)
      DraftedRepository.instance.savePost(
        Post(
          id: 901,
          title: 'Extra Backlog Idea 3',
          platform: PlatformType.tiktok,
          formatType: FormatType.short_form,
          isBacklog: true,
        ),
      );
      DraftedRepository.instance.savePost(
        Post(
          id: 902,
          title: 'Minimalist EDC Tech Pouch 2027',
          platform: PlatformType.instagram,
          formatType: FormatType.short_form,
          isBacklog: true,
        ),
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: FloatingBottomDock(onCenterAddTap: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(FloatingBottomDock)),
    );

    // Move focused month 3 months ahead where 0 seeded posts exist.
    final now = DateTime.now();
    container
        .read(focusedMonthProvider.notifier)
        .setFocusedMonth(DateTime(now.year, now.month + 3, 1));
    await tester.pumpAndSettle();

    // The seeded ready post from the current month must still appear on the badge.
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets(
      'BacklogSection expands beyond 3 items and opens PostDetailDrawer on tile tap',
      (WidgetTester tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final tempDir =
        Directory.systemTemp.createTempSync('drafted_backlog_expand_');
    addTearDown(() {
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    await tester.runAsync(() async {
      await DraftedRepository.instance.initialize(
        overrideDirectory: tempDir,
        forceReload: true,
        enableSupabase: false,
      );
      // Add 2 extra backlog posts so there are 4 total (> 3 threshold)
      DraftedRepository.instance.savePost(
        Post(
          id: 901,
          title: 'Extra Backlog Idea 3',
          platform: PlatformType.tiktok,
          formatType: FormatType.short_form,
          isBacklog: true,
        ),
      );
      DraftedRepository.instance.savePost(
        Post(
          id: 902,
          title: 'Minimalist EDC Tech Pouch 2027',
          platform: PlatformType.instagram,
          formatType: FormatType.short_form,
          isBacklog: true,
        ),
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BacklogSection(onQuickCaptureTap: () {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 4th seeded backlog item is hidden behind "Show all (4)" initially.
    expect(find.text('Show all (4)'), findsOneWidget);
    expect(find.text('Minimalist EDC Tech Pouch 2027'), findsNothing);

    await tester.tap(find.text('Show all (4)'));
    await tester.pumpAndSettle();

    expect(find.text('Minimalist EDC Tech Pouch 2027'), findsOneWidget);
    expect(find.text('Show less'), findsOneWidget);

    // Tapping a backlog tile opens PostDetailDrawer modal sheet.
    await tester.tap(find.text('Minimalist EDC Tech Pouch 2027'));
    await tester.pumpAndSettle();
    expect(find.text('CHECKLISTS WORKBENCH'), findsOneWidget);
  });

  testWidgets(
      'QuickCreateSheet schedules slots with non-midnight 7:30 PM timestamp',
      (WidgetTester tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final tempDir =
        Directory.systemTemp.createTempSync('drafted_quick_create_time_');
    addTearDown(() {
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    await tester.runAsync(() async {
      await DraftedRepository.instance.initialize(
        overrideDirectory: tempDir,
        forceReload: true,
        enableSupabase: false,
      );
      // Add 2 extra backlog posts so there are 4 total (> 3 threshold)
      DraftedRepository.instance.savePost(
        Post(
          id: 901,
          title: 'Extra Backlog Idea 3',
          platform: PlatformType.tiktok,
          formatType: FormatType.short_form,
          isBacklog: true,
        ),
      );
      DraftedRepository.instance.savePost(
        Post(
          id: 902,
          title: 'Minimalist EDC Tech Pouch 2027',
          platform: PlatformType.instagram,
          formatType: FormatType.short_form,
          isBacklog: true,
        ),
      );
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: CalendarScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Tap center "+" FAB to open _QuickCreateSheet.
    await tester.tap(find.byKey(const ValueKey('center_add_fab')));
    await tester.pumpAndSettle();

    expect(find.text('7:30 PM'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField).first,
      'Evening Lighting Test',
    );
    await tester.ensureVisible(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(CalendarScreen)),
    );
    final created = container
        .read(postsControllerProvider)
        .firstWhere((p) => p.title == 'Evening Lighting Test');
    expect(created.scheduledAt, isNotNull);
    expect(created.scheduledAt!.hour, 19);
    expect(created.scheduledAt!.minute, 30);
    expect(created.displayTimeLabel, '7:30 PM');
  });

  group('Owner-Only Demo Seeding (Merge Alongside Drafty Posts)', () {
    test(
        'merges 7 tech/keyboard posts with collision-safe IDs alongside existing Drafty post and never re-seeds after deletion',
        () async {
      final tempDir =
          Directory.systemTemp.createTempSync('drafted_owner_seed_test_');
      try {
        expect(
          DraftedRepository.isDemoOwnerEmail('riccocantos@gmail.com'),
          isTrue,
        );
        expect(
          DraftedRepository.isDemoOwnerEmail('alodivinnoriccocantos@gmail.com'),
          isTrue,
        );
        expect(
          DraftedRepository.isDemoOwnerEmail('someoneelse@gmail.com'),
          isFalse,
        );

        await DraftedRepository.instance.initialize(
          overrideDirectory: tempDir,
          forceReload: true,
          enableSupabase: false,
        );
        await DraftedRepository.instance.clearLocalCacheAndReset();

        // Simulate an existing Drafty-synced post already present in Supabase.
        await DraftedRepository.instance.hydrateRemotePosts([
          {
            'id': '336988778104',
            'title': 'The Impact of Coffee',
            'platform': 'linkedin',
            'platforms': ['linkedin'],
            'format_type': 'short_form',
            'scheduled_at': '2026-11-30T08:30:00+00:00',
            'display_time_label': '8:30 AM',
            'is_backlog': false,
            'status': 'to_shoot',
            'hook_preview': 'Hook: "How does coffee really affect you?"',
            'progress': 0.25,
          },
        ]);
        expect(DraftedRepository.instance.getAllPosts().length, 1);

        // 1. Merge demo posts alongside the existing Drafty post for owner email.
        final seeded = await DraftedRepository.instance.maybeSeedDemoOwnerAccount(
          userId: 'owner-uid-1',
          email: DraftedRepository.kDemoOwnerEmail,
        );
        expect(seeded, isTrue);

        final posts = DraftedRepository.instance.getAllPosts();
        // 1 existing Drafty post + 7 seeded tech/keyboard posts = 8 total.
        expect(posts.length, 8);
        expect(
          posts.any(
            (p) => p.id == 336988778104 && p.title == 'The Impact of Coffee',
          ),
          isTrue,
        );

        // Collision-safe IDs: none of the seeded posts use legacy 1..6 IDs.
        final seededOnly = posts.where((p) => p.id != 336988778104).toList();
        expect(seededOnly.every((p) => p.id >= 200000000), isTrue);

        // Ready IQUNIX EV63 post stays in Drafty's 12-digit range (`isPushedToDrafted`).
        expect(
          seededOnly.any(
            (p) =>
                p.title.contains('IQUNIX EV63') &&
                Post.isDraftyPostId(p.id) &&
                p.isPushedToDrafted &&
                p.status == PostStatus.ready,
          ),
          isTrue,
        );

        // Different userIds produce distinct deterministic IDs (zero cross-user PK collision).
        final ownerAIds = DatabaseSeeder.buildInitialPosts(userId: 'owner-uid-1')
            .map((p) => p.id)
            .toSet();
        final ownerBIds = DatabaseSeeder.buildInitialPosts(userId: 'owner-uid-2')
            .map((p) => p.id)
            .toSet();
        expect(ownerAIds.intersection(ownerBIds), isEmpty);

        expect(
          DraftedRepository.instance.getAllMilestoneStickers().length,
          3,
        );

        // 2. Delete all posts & simulate app restart -> must NOT re-seed!
        for (final p in List<Post>.from(posts)) {
          DraftedRepository.instance.deletePost(p.id);
        }
        await DraftedRepository.instance.flush();

        await DraftedRepository.instance.initialize(
          overrideDirectory: tempDir,
          forceReload: true,
          enableSupabase: false,
        );
        final seededAgain =
            await DraftedRepository.instance.maybeSeedDemoOwnerAccount(
          userId: 'owner-uid-1',
          email: DraftedRepository.kDemoOwnerEmail,
        );
        expect(seededAgain, isFalse);
      } finally {
        await DraftedRepository.instance.flush();
        if (tempDir.existsSync()) {
          try {
            tempDir.deleteSync(recursive: true);
          } catch (_) {}
        }
      }
    });

    test(
        'brand-new non-owner account with 0 remote posts stays empty and leaves Trend Radar untouched',
        () async {
      final tempDir =
          Directory.systemTemp.createTempSync('drafted_non_owner_seed_test_');
      try {
        await DraftedRepository.instance.initialize(
          overrideDirectory: tempDir,
          forceReload: true,
          enableSupabase: false,
        );
        final radarBefore =
            List.of(DraftedRepository.instance.getAllRadarEvents());

        // Clear posts and stickers to simulate a brand-new remote user
        for (final p in List<Post>.from(
          DraftedRepository.instance.getAllPosts(),
        )) {
          DraftedRepository.instance.deletePost(p.id);
        }
        for (final key in List<String>.from(
          DraftedRepository.instance.getAllMilestoneStickers().keys,
        )) {
          DraftedRepository.instance.setMilestoneSticker(key, null);
        }

        final seeded = await DraftedRepository.instance.maybeSeedDemoOwnerAccount(
          userId: 'other-user-uid',
          email: 'brandnewcreator@example.com',
        );

        expect(seeded, isFalse);
        expect(DraftedRepository.instance.getAllPosts(), isEmpty);
        expect(DraftedRepository.instance.getAllMilestoneStickers(), isEmpty);
        expect(
          DraftedRepository.instance.getAllRadarEvents().length,
          radarBefore.length,
        );
      } finally {
        await DraftedRepository.instance.flush();
        if (tempDir.existsSync()) {
          try {
            tempDir.deleteSync(recursive: true);
          } catch (_) {}
        }
      }
    });
  });
}
