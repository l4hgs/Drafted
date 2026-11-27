import 'dart:io';
import 'package:drafted/data/local/local_database.dart';
import 'package:drafted/data/models/post.dart';
import 'package:drafted/presentation/controllers/calendar_controller.dart';
import 'package:drafted/presentation/screens/publish_bridge_screen.dart';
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

      // Point Calendar to Dec 1, 2026.
      container
          .read(focusedMonthProvider.notifier)
          .setFocusedMonth(DateTime(2026, 12, 1));
      container
          .read(selectedDateProvider.notifier)
          .selectDate(DateTime(2026, 12, 1));

      expect(container.read(selectedDatePostsProvider), isEmpty);
      expect(container.read(pipelineSummaryProvider).scheduled, 0);

      // Simulate Supabase returning a Drafty-synced post for Dec 1, 2026.
      await DraftedRepository.instance.hydrateRemotePosts([
        {
          'id': '336988778104',
          'user_id': '12345678-1234-5678-1234-567812345678',
          'title': 'The Impact of Coffee on Your Life',
          'platform': 'instagram',
          'platforms': ['instagram', 'tiktok'],
          'format_type': 'short_form',
          'scheduled_at': '2026-12-01T10:30:00+00:00',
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

      final dec1Posts = container.read(selectedDatePostsProvider);
      expect(dec1Posts.length, 1);
      expect(dec1Posts.first.title, 'The Impact of Coffee on Your Life');

      final summary = container.read(pipelineSummaryProvider);
      expect(summary.scheduled, 1);
      expect(summary.ready, 0);
      expect(summary.published, 0);

      final dots =
          container.read(calendarDayPlatformDotsProvider(DateTime(2026, 12, 1)));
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

    // Handoff banner pairs DraftedPixelLogo(size: 20.0) with Drafty-synced post.
    expect(find.text('DRAFTY SYNC'), findsOneWidget);
    final handoffLogo =
        tester.widget<DraftedPixelLogo>(find.byType(DraftedPixelLogo));
    expect(handoffLogo.size, 20.0);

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
}
