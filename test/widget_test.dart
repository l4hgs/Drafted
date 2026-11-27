import 'dart:io';
import 'package:drafted/data/local/local_database.dart';
import 'package:drafted/data/models/post.dart';
import 'package:drafted/data/models/radar_event.dart';
import 'package:drafted/data/services/notification_service.dart';
import 'package:drafted/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

/// Scrolls [finder] to the vertical center of the viewport so it never lands
/// underneath the pinned frosted-glass header or floating bottom dock.
Future<void> scrollToCenter(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(
    tester.element(finder),
    alignment: 0.5,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });
  test('DraftedRepository persists and reloads posts from local JSON cache',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('drafted_repo_test_');
    try {
      await DraftedRepository.instance.initialize(
        overrideDirectory: tempDir,
        forceReload: true,
        enableSupabase: false,
      );

      final initialCount = DraftedRepository.instance.getAllPosts().length;
      final created = Post(
        id: 999,
        title: 'Offline Persistence Smoke Post',
        platform: PlatformType.tiktok,
        formatType: FormatType.short_form,
        isBacklog: true,
      );
      DraftedRepository.instance.savePost(created);
      await DraftedRepository.instance.flush();

      // Re-initialize from the same directory to verify disk hydration.
      await DraftedRepository.instance.initialize(
        overrideDirectory: tempDir,
        forceReload: true,
        enableSupabase: false,
      );

      final reloaded = DraftedRepository.instance.getAllPosts();
      expect(reloaded.length, initialCount + 1);
      expect(
        reloaded.any((p) => p.title == 'Offline Persistence Smoke Post'),
        isTrue,
      );
    } finally {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    }
  });

  testWidgets(
      'Drafted Screen 1 & Screen 2 (PostDetailDrawer) render and sync state reactively',
      (WidgetTester tester) async {
    final tempDir = Directory.systemTemp.createTempSync('drafted_widget_test_');
    addTearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    await tester.runAsync(() async {
      await DraftedRepository.instance.initialize(
        overrideDirectory: tempDir,
        forceReload: true,
        enableSupabase: false,
      );
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: DraftedApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Screen 1 Calendar Dashboard (anchored to real current date)
    final today = DateTime.now();
    expect(find.text('Drafted'), findsNothing);
    expect(find.text('Calendar'), findsWidgets);
    expect(find.text(DateFormat('MMM yyyy').format(today)), findsOneWidget);
    expect(find.text(DateFormat('EEEE, MMM d').format(today)), findsOneWidget);
    expect(find.text('Desk Setup Tour: Minimalist 2027 Workspace'), findsOneWidget);

    // Switch to Screen 2 (Tasks / Checklists workbench)
    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();

    expect(find.text('Production Tasks'), findsOneWidget);
    expect(find.text('Phase 1: Pre-Production'), findsOneWidget);
    expect(find.text('Phase 2: Production & Filming'), findsOneWidget);

    final verticalScrollable = find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    ).first;

    await tester.scrollUntilVisible(
      find.text('Phase 3: Post-Production & Polish'),
      300,
      scrollable: verticalScrollable,
    );
    expect(find.text('Phase 3: Post-Production & Polish'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Metadata Vault'),
      300,
      scrollable: verticalScrollable,
    );
    expect(find.text('Metadata Vault'), findsOneWidget);
  });

  testWidgets(
      'Screen 3 (RadarScreen) filters events, creates custom trend, and converts to draft',
      (WidgetTester tester) async {
    final tempDir = Directory.systemTemp.createTempSync('drafted_radar_test_');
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
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: DraftedApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Navigate to Radar tab (activeTab == 2)
    await tester.tap(find.text('Radar'));
    await tester.pumpAndSettle();

    expect(find.text('Trend Radar'), findsOneWidget);
    expect(find.text('Creative Radar'), findsOneWidget);
    expect(
      find.text('Apple Winter M6 Studio & Vision Pro 2 Keynote'),
      findsOneWidget,
    );

    // 2. Test Lead Window filtering ('3D' shows only the 3-day tech drop)
    await tester.tap(find.text('3D'));
    await tester.pumpAndSettle();
    expect(
      find.text('Apple Winter M6 Studio & Vision Pro 2 Keynote'),
      findsNothing,
    );
    expect(
      find.text('72-Hour Flash Audio Plugin Drop & Review'),
      findsOneWidget,
    );

    // Reset lead window to 'All' and filter by 'Pop Culture'
    await tester.tap(find.text('All').first);
    await tester.pumpAndSettle();
    await scrollToCenter(tester, find.text('Pop Culture'));
    await tester.tap(find.text('Pop Culture'));
    await tester.pumpAndSettle();
    expect(
      find.text('Halloween Spooky Studio Transformation'),
      findsOneWidget,
    );

    // 3. Test 1-tap Convert to Draft + View on Calendar SnackBar
    await scrollToCenter(tester, find.text('Convert to Draft').first);
    await tester.tap(find.text('Convert to Draft').first);
    await tester.pumpAndSettle();
    expect(find.text('Drafted ✓'), findsOneWidget);
    expect(find.text('View on Calendar'), findsOneWidget);

    // 4. Test Custom Trend Opportunity modal
    final radarVertical = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('+ Add Custom Trend Opportunity'),
      300,
      scrollable: radarVertical,
    );
    await tester.tap(find.text('+ Add Custom Trend Opportunity'));
    await tester.pumpAndSettle();

    expect(find.text('New Radar Signal'), findsOneWidget);
    await tester.enterText(
      find.byType(EditableText).first,
      'Custom Q4 Lens Launch',
    );
    await tester.tap(find.text('Pin to Radar Engine'));
    await tester.pumpAndSettle();

    // Switch category back to 'All' and verify the custom signal appears
    await tester.scrollUntilVisible(
      find.text('Creative Radar'),
      -300,
      scrollable: radarVertical,
    );
    await scrollToCenter(tester, find.text('All').last);
    await tester.tap(find.text('All').last);
    await tester.pumpAndSettle();
    expect(find.text('Custom Q4 Lens Launch'), findsOneWidget);
  });

  testWidgets(
      'Screen 4 (PublishBridgeScreen) copies caption payload and marks post as published',
      (WidgetTester tester) async {
    final tempDir =
        Directory.systemTemp.createTempSync('drafted_publish_test_');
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
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: DraftedApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Navigate to Publish Bridge tab (activeTab == 3)
    await tester.tap(find.text('Publish'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Publish Bridge'), findsOneWidget);
    expect(find.text('PUB-04'), findsOneWidget);
    expect(find.text('Top 5 AI Audio Tools for Mobile Creators'), findsWidgets);

    final publishScroll = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;

    // 2. Scroll to and tap 1-Tap Clipboard Copy CTA
    await tester.drag(publishScroll, const Offset(0, -350));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Copy Caption & Hashtags'), findsOneWidget);

    await tester.tap(find.text('Copy Caption & Hashtags'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Copied to Clipboard ✓'), findsWidgets);

    // 3. Verify deep-link launcher & Mark as Published transition
    await tester.drag(publishScroll, const Offset(0, -450));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Launch YouTube Studio'), findsOneWidget);
    expect(find.text('Mark as Published'), findsOneWidget);

    await tester.tap(find.text('Mark as Published'));
    await tester.pump(const Duration(seconds: 3));

    // Queue advances to next ready post & ready badge count decreases from 4 to 3
    expect(find.text('3'), findsOneWidget);
  });

  test('NotificationService executes safely in headless test environments',
      () async {
    await NotificationService.instance.initialize(enablePlatform: false);
    expect(NotificationService.instance.isInitialized, isTrue);

    final futurePost = Post(
      id: 777,
      title: 'Future Launch Short',
      platform: PlatformType.tiktok,
      formatType: FormatType.short_form,
      scheduledAt: DateTime.now().add(const Duration(days: 3)),
      status: PostStatus.ready,
    );

    await NotificationService.instance.schedulePostReminder(futurePost);
    expect(NotificationService.instance.scheduledPostKeys.contains('777'), isTrue);

    await NotificationService.instance.cancelPostReminder('777');
    expect(NotificationService.instance.scheduledPostKeys.contains('777'), isFalse);

    final futureRadar = RadarEvent(
      id: 888,
      title: 'Future Keynote',
      date: DateTime.now().add(const Duration(days: 20)),
      category: 'tech',
      defaultLeadDays: 7,
    );
    await NotificationService.instance.scheduleRadarAlert(futureRadar, 7);
    expect(
      NotificationService.instance.scheduledRadarKeys.contains('888'),
      isTrue,
    );
    await NotificationService.instance.cancelRadarAlert('888');
    expect(
      NotificationService.instance.scheduledRadarKeys.contains('888'),
      isFalse,
    );
  });

  testWidgets(
      'Calendar Milestone Stickers can be assigned, displayed, and cleared (CAL-04)',
      (WidgetTester tester) async {
    final tempDir =
        Directory.systemTemp.createTempSync('drafted_sticker_test_');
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
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: DraftedApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap "+ Sticker" on Saturday, Oct 24
    final stickerBtn = find.text('+ Sticker');
    await scrollToCenter(tester, stickerBtn);
    await tester.tap(stickerBtn);
    await tester.pumpAndSettle();

    expect(find.text('Pin Milestone Sticker'), findsOneWidget);
    await tester.tap(find.text('Brand Deal').last);
    await tester.pumpAndSettle();

    // Active sticker pill now displays "Brand Deal" on the focus day header
    expect(find.text('+ Sticker'), findsNothing);
    expect(find.text('Brand Deal'), findsWidgets);

    // Reopen picker and clear sticker
    await tester.tap(find.text('Brand Deal').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear Sticker'));
    await tester.pumpAndSettle();

    expect(find.text('+ Sticker'), findsOneWidget);
  });

  testWidgets(
      'End-to-end creator journey: toggle subtask syncs Screen 1, schedule backlog, convert Radar to Calendar',
      (WidgetTester tester) async {
    final tempDir =
        Directory.systemTemp.createTempSync('drafted_e2e_journey_test_');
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
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: DraftedApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Verify initial Screen 1 focus day card is at 65%
    expect(find.text('65%'), findsOneWidget);

    // 2. Open Tasks tab (Screen 2) and check off a pending Post-Production task
    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();

    final tasksScroll = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Sound Design & Dynamic Captions'),
      300,
      scrollable: tasksScroll,
    );
    await scrollToCenter(tester, find.text('Sound Design & Dynamic Captions'));
    await tester.tap(find.text('Sound Design & Dynamic Captions'));
    await tester.pumpAndSettle();

    // Return to Calendar tab (Screen 1) -> card progress updated reactively to 88% (7/8)
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('88%'), findsOneWidget);

    // 3. Scroll down to Backlog Staging and 1-tap schedule "Camera Rig Breakdown"
    final calScroll = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Camera Rig Breakdown'),
      300,
      scrollable: calScroll,
    );
    final today = DateTime.now();
    final todayShort = DateFormat('MMM d').format(today);
    final scheduleTooltip = 'Schedule onto $todayShort';

    await scrollToCenter(tester, find.byTooltip(scheduleTooltip).first);
    expect(find.text('4 ideas'), findsOneWidget);

    await tester.tap(find.byTooltip(scheduleTooltip).first);
    await tester.pumpAndSettle();
    expect(find.text('3 ideas'), findsOneWidget);

    // Allow the backlog confirmation SnackBar to dismiss before tapping bottom dock
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // 4. Convert a Radar event on Screen 3 and tap "View on Calendar"
    await tester.tap(find.text('Radar'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -180));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Convert to Draft').first);
    await tester.pumpAndSettle();
    expect(find.text('View on Calendar'), findsOneWidget);

    await tester.tap(find.text('View on Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Calendar'), findsWidgets);
    final expectedRadarDate = DateTime(today.year, today.month, today.day)
        .add(const Duration(days: 14));
    expect(
      find.text(DateFormat('MMM yyyy').format(expectedRadarDate)),
      findsOneWidget,
    );
  });
}
