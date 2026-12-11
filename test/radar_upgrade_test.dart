import 'dart:io';
import 'package:drafted/data/local/local_database.dart';
import 'package:drafted/data/models/post.dart';
import 'package:drafted/data/models/radar_event.dart';
import 'package:drafted/data/seeds/database_seeder.dart';
import 'package:drafted/presentation/controllers/calendar_controller.dart';
import 'package:drafted/presentation/screens/radar_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Curated Rolling Annual Creator Calendar', () {
    test(
        'always surfaces seasonally accurate events within 45 days with zero past dates and wraps into next year',
        () {
      // December 11 -> should include Dec 12..Dec 29 AND wrap to Jan 1..Jan 18 of next year,
      // and must NEVER include October Halloween!
      final dec11 = DateTime(2026, 12, 11);
      final decEvents = DatabaseSeeder.buildInitialRadarEvents(
        referenceDate: dec11,
      );

      expect(decEvents, isNotEmpty);
      expect(
        decEvents.every((e) {
          final days = e.daysRemaining(from: dec11);
          return days >= 0 && days <= 45;
        }),
        isTrue,
      );
      expect(
        decEvents.any((e) => e.title.contains('Spooky')),
        isFalse,
      );
      expect(
        decEvents.any(
          (e) => e.title.contains('CES') && e.date.year == 2027,
        ),
        isTrue,
      );

      // Verify chronological sorting
      for (var i = 1; i < decEvents.length; i++) {
        expect(
          decEvents[i].date.isBefore(decEvents[i - 1].date),
          isFalse,
        );
      }

      // Check June -> WWDC / Summer Game Fest appear, no December holidays
      final jun1 = DateTime(2026, 6, 1);
      final junEvents = DatabaseSeeder.buildInitialRadarEvents(
        referenceDate: jun1,
      );
      expect(junEvents.any((e) => e.title.contains('WWDC')), isTrue);
      expect(
        junEvents.any((e) => e.title.contains('Black Friday')),
        isFalse,
      );
    });
  });

  group('RadarEvent dynamic countdown & user-scoped Supabase IDs', () {
    test('dynamicCountdownLabel computes live labels accurately', () {
      final today = DateTime(2026, 12, 11);
      RadarEvent makeEvent(int offsetDays) => RadarEvent(
            id: 201,
            title: 'Test',
            date: today.add(Duration(days: offsetDays)),
            category: 'tech',
          );

      expect(makeEvent(-2).dynamicCountdownLabel(from: today), 'Past');
      expect(makeEvent(0).dynamicCountdownLabel(from: today), 'Today');
      expect(makeEvent(1).dynamicCountdownLabel(from: today), 'Tomorrow');
      expect(makeEvent(5).dynamicCountdownLabel(from: today), 'In 5 days');
      expect(makeEvent(14).dynamicCountdownLabel(from: today), 'In 2 weeks');
    });

    test('toJson(userId) scopes PK to prevent multi-user collisions and fromJson parses cleanly',
        () {
      final event = RadarEvent(
        id: 105,
        title: 'User Scoped Signal',
        date: DateTime(2027, 2, 20),
        category: 'gaming',
        defaultLeadDays: 7,
      );

      final remoteJson = event.toJson(userId: 'user-abc-123');
      expect(remoteJson['id'], 'user-abc-123_105');
      expect(remoteJson['user_id'], 'user-abc-123');

      final parsed = RadarEvent.fromJson(remoteJson);
      expect(parsed.id, 105);
      expect(parsed.title, 'User Scoped Signal');
    });
  });

  group('RadarController — markAllRead, dismiss persistence, edit & convertToDraft',
      () {
    test(
        'dismissed curated seeds persist across restarts and never re-appear',
        () async {
      final tempDir =
          Directory.systemTemp.createTempSync('drafted_radar_dismiss_');
      final container = ProviderContainer();
      try {
        await DraftedRepository.instance.initialize(
          overrideDirectory: tempDir,
          forceReload: true,
          enableSupabase: false,
        );

        final initialEvents = container.read(radarControllerProvider);
        expect(initialEvents, isNotEmpty);
        final firstSeed = initialEvents.first;

        // Dismiss the first curated seed and flush to disk
        container
            .read(radarControllerProvider.notifier)
            .deleteEvent(firstSeed.id);
        await DraftedRepository.instance.flush();

        expect(
          container
              .read(radarControllerProvider)
              .any((e) => e.id == firstSeed.id),
          isFalse,
        );

        // Simulate cold restart -> dismissed seed must remain absent
        await DraftedRepository.instance.initialize(
          overrideDirectory: tempDir,
          forceReload: true,
          enableSupabase: false,
        );
        expect(
          DraftedRepository.instance
              .getAllRadarEvents()
              .any((e) => e.id == firstSeed.id),
          isFalse,
        );
      } finally {
        container.dispose();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    });

    test(
        'markAllRead clears unread flags and convertToDraft honors custom platform & format',
        () async {
      final tempDir =
          Directory.systemTemp.createTempSync('drafted_radar_convert_');
      final container = ProviderContainer();
      try {
        await DraftedRepository.instance.initialize(
          overrideDirectory: tempDir,
          forceReload: true,
          enableSupabase: false,
        );

        final before = container.read(radarControllerProvider);
        expect(before.any((e) => e.isUnread), isTrue);

        // markAllRead clears every unread flag
        container.read(radarControllerProvider.notifier).markAllRead();
        final afterRead = container.read(radarControllerProvider);
        expect(afterRead.any((e) => e.isUnread), isFalse);

        // Convert with explicit user-selected PlatformType & FormatType
        final target = afterRead.first;
        container.read(radarControllerProvider.notifier).convertToDraft(
              target.id,
              platform: PlatformType.linkedin,
              formatType: FormatType.long_video,
              targetTime: const TimeOfDay(hour: 11, minute: 15),
            );

        final createdPost = container
            .read(postsControllerProvider)
            .firstWhere((p) => p.title == target.title);
        expect(createdPost.platform, PlatformType.linkedin);
        expect(createdPost.formatType, FormatType.long_video);
        expect(createdPost.scheduledAt?.hour, 11);
        expect(createdPost.scheduledAt?.minute, 15);
        expect(createdPost.displayTimeLabel, '11:15 AM');
      } finally {
        container.dispose();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    });
  });

  testWidgets(
      'RadarScreen hides past events, filters by actual daysRemaining, marks all read on open, and supports Convert picker + Dismiss',
      (WidgetTester tester) async {
    final tempDir =
        Directory.systemTemp.createTempSync('drafted_radar_widget_upgrade_');
    addTearDown(() {
      if (tempDir.existsSync()) {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    await tester.runAsync(() async {
      await DraftedRepository.instance.initialize(
        overrideDirectory: tempDir,
        forceReload: true,
        enableSupabase: false,
      );
      // Clear default seeds and add 3 deterministic events: Past (-2d), 2d, 10d
      for (final e in List<RadarEvent>.from(
        DraftedRepository.instance.getAllRadarEvents(),
      )) {
        DraftedRepository.instance.deleteRadarEvent(e.id);
      }
      DraftedRepository.instance.saveRadarEvent(
        RadarEvent(
          id: 301,
          title: 'Expired Past Event',
          date: today.subtract(const Duration(days: 2)),
          category: 'tech',
          defaultLeadDays: 3,
        ),
      );
      DraftedRepository.instance.saveRadarEvent(
        RadarEvent(
          id: 302,
          title: 'Two-Day Flash Drop',
          date: today.add(const Duration(days: 2)),
          category: 'tech',
          defaultLeadDays: 14, // static leadDays is 14, actual daysRemaining is 2!
        ),
      );
      DraftedRepository.instance.saveRadarEvent(
        RadarEvent(
          id: 303,
          title: 'Ten-Day Retail Wave',
          date: today.add(const Duration(days: 10)),
          category: 'retail',
          defaultLeadDays: 3, // static leadDays is 3, actual daysRemaining is 10!
        ),
      );
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: RadarScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Past event is hidden; upcoming events are visible and marked read on open.
    expect(find.text('Expired Past Event'), findsNothing);
    expect(find.text('Two-Day Flash Drop'), findsOneWidget);
    expect(find.text('Ten-Day Retail Wave'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(RadarScreen)),
    );
    expect(
      container.read(radarControllerProvider).any((e) => e.isUnread),
      isFalse,
    );

    // 2. '3D' filters by real daysRemaining (shows 2d event, hides 10d event despite defaultLeadDays=3).
    await tester.tap(find.text('3D'));
    await tester.pumpAndSettle();
    expect(find.text('Two-Day Flash Drop'), findsOneWidget);
    expect(find.text('Ten-Day Retail Wave'), findsNothing);

    // 3. Open Convert to Draft picker, switch platform to LinkedIn, and queue.
    await tester.tap(find.text('Convert to Draft').first);
    await tester.pumpAndSettle();
    expect(find.text('Queue to Calendar'), findsOneWidget);

    await tester.tap(find.text('LinkedIn'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();

    expect(find.text('Drafted ✓'), findsOneWidget);
    final queued = container
        .read(postsControllerProvider)
        .firstWhere((p) => p.title == 'Two-Day Flash Drop');
    expect(queued.platform, PlatformType.linkedin);

    // 4. Dismiss signal removes it from the list.
    await tester.tap(find.byTooltip('Dismiss signal').first);
    await tester.pumpAndSettle();
    expect(find.text('Two-Day Flash Drop'), findsNothing);
  });
}
