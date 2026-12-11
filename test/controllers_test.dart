import 'dart:io';
import 'package:drafted/data/local/local_database.dart';
import 'package:drafted/data/models/post.dart';
import 'package:drafted/data/services/notification_service.dart';
import 'package:drafted/presentation/controllers/calendar_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;
  late ProviderContainer container;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('drafted_ctrl_test_');
    await DraftedRepository.instance.initialize(
      overrideDirectory: tempDir,
      forceReload: true,
      enableSupabase: false,
    );
    await NotificationService.instance.initialize(enablePlatform: false);
    container = ProviderContainer();
  });

  tearDown(() async {
    container.dispose();
    await DraftedRepository.instance.flush();
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  group('PostsController — Reactive Status Lifecycle', () {
    test(
        'transitions accurately from idea -> to_shoot -> editing -> ready -> published',
        () {
      final controller = container.read(postsControllerProvider.notifier);

      // Create a fresh Short-Form post (0% complete -> idea)
      controller.createPost(
        title: 'Lifecycle Test Short',
        platform: PlatformType.tiktok,
        formatType: FormatType.short_form,
        scheduledAt: DateTime(2026, 10, 26, 15, 0),
      );

      Post current() => container
          .read(postsControllerProvider)
          .firstWhere((p) => p.title == 'Lifecycle Test Short');

      expect(current().status, PostStatus.idea);
      expect(current().progress, 0.0);
      expect(current().subtaskItems.length, 8);

      // Complete 1 Pre-Production task (1/3 pre-prod done -> to_shoot)
      controller.toggleSubtask(current().id, 0);
      expect(current().status, PostStatus.to_shoot);
      expect(current().progress, closeTo(1 / 8, 0.001));

      // Complete remaining 2 Pre-Production tasks (3/3 pre-prod done -> editing)
      controller.toggleSubtask(current().id, 1);
      controller.toggleSubtask(current().id, 2);
      expect(current().status, PostStatus.editing);
      expect(current().progress, closeTo(3 / 8, 0.001));

      // Complete all remaining subtasks (8/8 -> ready)
      for (var i = 3; i < 8; i++) {
        controller.toggleSubtask(current().id, i);
      }
      expect(current().status, PostStatus.ready);
      expect(current().progress, 1.0);

      // Mark as Published -> published + 100%
      controller.markAsPublished(current().id);
      expect(current().status, PostStatus.published);
      expect(current().progress, 1.0);
    });
  });

  group('PostsController — Format-Aware Template Injection', () {
    test('changeFormatType replaces subtasks across all 4 FormatTypes', () {
      final controller = container.read(postsControllerProvider.notifier);
      const targetId = 1;

      controller.changeFormatType(targetId, FormatType.carousel);
      var post = container
          .read(postsControllerProvider)
          .firstWhere((p) => p.id == targetId);
      expect(post.formatType, FormatType.carousel);
      expect(post.subtaskItems.length, 6);
      expect(post.status, PostStatus.idea);
      expect(post.progress, 0.0);

      controller.changeFormatType(targetId, FormatType.long_video);
      post = container
          .read(postsControllerProvider)
          .firstWhere((p) => p.id == targetId);
      expect(post.formatType, FormatType.long_video);
      expect(post.subtaskItems.length, 6);

      controller.changeFormatType(targetId, FormatType.brand_deal);
      post = container
          .read(postsControllerProvider)
          .firstWhere((p) => p.id == targetId);
      expect(post.formatType, FormatType.brand_deal);
      expect(post.subtaskItems.length, 7);
      expect(
        post.subtaskItems.any((t) => t.title.contains('#ad')),
        isTrue,
      );

      controller.changeFormatType(targetId, FormatType.short_form);
      post = container
          .read(postsControllerProvider)
          .firstWhere((p) => p.id == targetId);
      expect(post.formatType, FormatType.short_form);
      expect(post.subtaskItems.length, 8);
    });
  });

  group('Relative Subtask Due Dates & Rescheduling', () {
    test('computeSubtaskDueDate shifts cleanly when scheduledAt changes', () {
      final initialSchedule = DateTime(2026, 10, 24, 16, 30);
      expect(
        computeSubtaskDueDate(initialSchedule, -3),
        DateTime(2026, 10, 21, 16, 30),
      );
      expect(
        computeSubtaskDueDate(initialSchedule, 0),
        DateTime(2026, 10, 24, 16, 30),
      );

      // Reschedule Post 1 forward by 5 days -> Oct 29
      final newSchedule = DateTime(2026, 10, 29, 14, 0);
      container.read(postsControllerProvider.notifier).updatePostDetails(
            1,
            scheduledAt: newSchedule,
          );

      final updated =
          container.read(postsControllerProvider).firstWhere((p) => p.id == 1);
      expect(updated.scheduledAt, newSchedule);

      final firstTask = updated.subtaskItems.first;
      expect(firstTask.relativeOffsetDays, -5);
      expect(
        computeSubtaskDueDate(updated.scheduledAt!, firstTask.relativeOffsetDays),
        DateTime(2026, 10, 24, 14, 0),
      );
    });
  });

  group('Custom Checklist Presets Persistence', () {
    test('savePostChecklistAsPreset persists across simulated cold restarts',
        () async {
      final controller = container.read(postsControllerProvider.notifier);

      // Add a custom subtask to Post 1 (short_form) and save as preset
      controller.addSubtask(
        1,
        title: 'Custom Sound LUT Check',
        phase: SubtaskPhase.post_prod,
        relativeOffsetDays: -1,
      );
      controller.savePostChecklistAsPreset(1);
      await DraftedRepository.instance.flush();

      // Simulate cold restart from disk
      await DraftedRepository.instance.initialize(
        overrideDirectory: tempDir,
        forceReload: true,
        enableSupabase: false,
      );

      final template =
          DraftedRepository.instance.getChecklistTemplate(FormatType.long_video);
      expect(
        template.any((t) => t.title == 'Custom Sound LUT Check'),
        isTrue,
      );
      expect(template.every((t) => !t.isCompleted), isTrue);
    });
  });

  group('Backlog, Pipeline Summary & Calendar Dots Synchronization', () {
    test('scheduleBacklogPost and deletePost keep derived providers in sync',
        () {
      final initialSummary = container.read(pipelineSummaryProvider);
      final initialBacklog = container.read(backlogPostsProvider);
      expect(initialBacklog.isNotEmpty, isTrue);

      final backlogItem = initialBacklog.firstWhere(
        (p) => p.subtaskItems.every((t) => !t.isCompleted),
        orElse: () => initialBacklog.first,
      );
      final focused = container.read(focusedMonthProvider);
      final maxDay = DateTime(focused.year, focused.month + 1, 0).day;
      var targetDate = DateTime(focused.year, focused.month, 3);
      for (var d = 1; d <= maxDay; d++) {
        final candidate = DateTime(focused.year, focused.month, d);
        if (container.read(calendarDayPlatformDotsProvider(candidate)).isEmpty) {
          targetDate = candidate;
          break;
        }
      }

      // Schedule backlog item onto an empty day in the focused month
      expect(
        container.read(calendarDayPlatformDotsProvider(targetDate)),
        isEmpty,
      );

      container
          .read(postsControllerProvider.notifier)
          .scheduleBacklogPost(backlogItem.id, targetDate);

      expect(
        container.read(backlogPostsProvider).length,
        initialBacklog.length - 1,
      );
      expect(
        container.read(pipelineSummaryProvider).scheduled,
        initialSummary.scheduled + 1,
      );
      expect(
        container.read(calendarDayPlatformDotsProvider(targetDate)),
        contains(backlogItem.platform),
      );
      final scheduledItem = container
          .read(postsControllerProvider)
          .firstWhere((p) => p.id == backlogItem.id);
      expect(scheduledItem.progress, 0.0);

      // Deleting the scheduled post removes its calendar dot & decrements summary
      container.read(postsControllerProvider.notifier).deletePost(backlogItem.id);
      expect(
        container.read(pipelineSummaryProvider).scheduled,
        initialSummary.scheduled,
      );
      expect(
        container.read(calendarDayPlatformDotsProvider(targetDate)),
        isEmpty,
      );
    });
  });

  group('RadarController & MilestoneStickersController', () {
    test('addCustomEvent, convertToDraft, and sticker persistence work end-to-end',
        () async {
      final radarCtrl = container.read(radarControllerProvider.notifier);
      final initialEventsCount = container.read(radarControllerProvider).length;

      radarCtrl.addCustomEvent(
        title: 'Creator Expo 2026',
        targetDate: DateTime(2026, 11, 5),
        leadDays: 7,
        notes: 'Behind the scenes vlog',
        category: 'tech',
      );

      final events = container.read(radarControllerProvider);
      expect(events.length, initialEventsCount + 1);
      final customEvent =
          events.firstWhere((e) => e.title == 'Creator Expo 2026');
      expect(customEvent.isConvertedToDraft, isFalse);

      // Convert to draft -> creates scheduled post on Nov 5
      final postsBefore = container.read(postsControllerProvider).length;
      radarCtrl.convertToDraft(customEvent.id);

      final converted = container
          .read(radarControllerProvider)
          .firstWhere((e) => e.id == customEvent.id);
      expect(converted.isConvertedToDraft, isTrue);
      expect(converted.isUnread, isFalse);
      expect(container.read(postsControllerProvider).length, postsBefore + 1);

      // Pin & persist a Milestone Sticker
      final stickerDate = DateTime(2026, 10, 24);
      final stickerCtrl =
          container.read(milestoneStickersControllerProvider.notifier);
      stickerCtrl.setSticker(stickerDate, MilestoneStickerType.brandDeal);
      expect(
        container.read(milestoneStickersControllerProvider)['2026-10-24'],
        MilestoneStickerType.brandDeal,
      );

      await DraftedRepository.instance.flush();

      // Reload from disk and verify sticker persisted
      await DraftedRepository.instance.initialize(
        overrideDirectory: tempDir,
        forceReload: true,
        enableSupabase: false,
      );
      expect(
        DraftedRepository.instance.getAllMilestoneStickers()['2026-10-24'],
        MilestoneStickerType.brandDeal,
      );

      // Clear sticker
      stickerCtrl.setSticker(stickerDate, null);
      expect(
        container
            .read(milestoneStickersControllerProvider)
            .containsKey('2026-10-24'),
        isFalse,
      );
    });
  });
}
