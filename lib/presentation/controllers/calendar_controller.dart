import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../data/local/local_database.dart';
import '../../data/models/post.dart';
import '../../data/models/radar_event.dart';
import '../../data/models/subtask.dart';
import '../../data/seeds/database_seeder.dart';
import '../../data/services/notification_service.dart';

part 'calendar_controller.g.dart';

/// Immutable summary model for the Butter-Yellow Pipeline Summary Strip.
@immutable
class PipelineSummary {
  final int scheduled;
  final int ready;
  final int published;

  const PipelineSummary({
    required this.scheduled,
    required this.ready,
    required this.published,
  });
}

/// Checks if two [DateTime] instances fall on the same calendar day.
bool isSameCalendarDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Formats a [DateTime] into a canonical `'YYYY-MM-DD'` sticker date key.
String formatCalendarDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Computes the concrete due [DateTime] for a [Subtask] relative to [scheduledAt].
DateTime computeSubtaskDueDate(DateTime scheduledAt, int relativeOffsetDays) {
  return DateTime(
    scheduledAt.year,
    scheduledAt.month,
    scheduledAt.day + relativeOffsetDays,
    scheduledAt.hour,
    scheduledAt.minute,
  );
}

// ── 1. Selected Calendar Date Notifier ───────────────────────────────────────

@riverpod
class SelectedDate extends _$SelectedDate {
  @override
  DateTime build() => DatabaseSeeder.initialSelectedDate;

  void selectDate(DateTime date) {
    state = DateTime(date.year, date.month, date.day);
  }
}

// ── 2. Focused Calendar Month Notifier ───────────────────────────────────────

@riverpod
class FocusedMonth extends _$FocusedMonth {
  @override
  DateTime build() => DatabaseSeeder.initialFocusedMonth;

  void setFocusedMonth(DateTime month) {
    state = DateTime(month.year, month.month, 1);
  }

  void previousMonth() {
    state = DateTime(state.year, state.month - 1, 1);
  }

  void nextMonth() {
    state = DateTime(state.year, state.month + 1, 1);
  }
}

// ── 3. View Mode Switcher ('Month' vs 'Agenda') ──────────────────────────────

@riverpod
class CalendarViewModeNotifier extends _$CalendarViewModeNotifier {
  @override
  CalendarViewMode build() => CalendarViewMode.month;

  void setViewMode(CalendarViewMode mode) {
    state = mode;
  }

  void toggle() {
    state = state == CalendarViewMode.month
        ? CalendarViewMode.agenda
        : CalendarViewMode.month;
  }
}

// ── 4. Active Bottom Dock Navigation Tab ─────────────────────────────────────

@riverpod
class ActiveNavTab extends _$ActiveNavTab {
  @override
  int build() => 0;

  void selectTab(int index) {
    state = index;
  }
}

// ── 5. Active Post ID for Screen 2 (Checklists / Post Detail Drawer) ─────────

@riverpod
class ActiveChecklistPostId extends _$ActiveChecklistPostId {
  @override
  int build() => 1;

  void selectPost(int postId) {
    state = postId;
  }
}

// ── 5b. Active Post ID for Screen 4 (Native Publish Bridge) ──────────────────

@riverpod
class ActivePublishPostId extends _$ActivePublishPostId {
  @override
  int? build() => null;

  void selectPost(int? postId) {
    state = postId;
  }
}

// ── 6. Master Posts Repository Notifier ──────────────────────────────────────

@riverpod
class PostsController extends _$PostsController {
  @override
  List<Post> build() {
    final sub = DraftedRepository.instance.onChanges.listen((_) {
      state = DraftedRepository.instance.getAllPosts();
    });
    ref.onDispose(sub.cancel);
    return DraftedRepository.instance.getAllPosts();
  }

  /// Computes reactive [PostStatus] from subtask completion across phases:
  /// - 0% done -> `PostStatus.idea`
  /// - Pre-Production incomplete -> `PostStatus.to_shoot`
  /// - Pre-Production complete, Prod/Post-Prod in progress -> `PostStatus.editing`
  /// - 100% pre-post tasks checked -> `PostStatus.ready` (or preserves `published`)
  PostStatus _deriveStatusFromSubtasks(
    List<Subtask> subtasks,
    PostStatus currentStatus,
  ) {
    if (subtasks.isEmpty) return currentStatus;

    final completedCount = subtasks.where((t) => t.isCompleted).length;
    if (completedCount == 0) {
      return PostStatus.idea;
    }
    if (completedCount >= subtasks.length) {
      return currentStatus == PostStatus.published
          ? PostStatus.published
          : PostStatus.ready;
    }

    final preProdTasks =
        subtasks.where((t) => t.phase == SubtaskPhase.pre_prod).toList();
    final allPreProdDone =
        preProdTasks.isNotEmpty && preProdTasks.every((t) => t.isCompleted);

    return allPreProdDone ? PostStatus.editing : PostStatus.to_shoot;
  }

  /// Recalculates progress ratio and status for [post] given [updatedSubtasks].
  Post _recalculatePostWithSubtasks(Post post, List<Subtask> updatedSubtasks) {
    final normalized = [
      for (var i = 0; i < updatedSubtasks.length; i++)
        updatedSubtasks[i].copyWith(orderIndex: i),
    ];
    final completed = normalized.where((t) => t.isCompleted).length;
    final ratio =
        normalized.isEmpty ? 0.0 : completed / normalized.length;
    final nextStatus = _deriveStatusFromSubtasks(normalized, post.status);

    final updated = post.copyWith(
      subtaskItems: normalized,
      progress: ratio,
      status: nextStatus,
    );
    DraftedRepository.instance.savePost(updated);
    return updated;
  }

  /// Assigns an unscheduled backlog item onto [targetDate] in 1 tap.
  void scheduleBacklogPost(int postId, DateTime targetDate) {
    final targetSlot =
        DateTime(targetDate.year, targetDate.month, targetDate.day, 18, 0);
    state = [
      for (final post in state)
        if (post.id == postId)
          () {
            final completedCount =
                post.subtaskItems.where((t) => t.isCompleted).length;
            final actualProgress = post.subtaskItems.isEmpty
                ? 0.0
                : completedCount / post.subtaskItems.length;
            final updated = post.copyWith(
              isBacklog: false,
              scheduledAt: targetSlot,
              displayTimeLabel: '6:00 PM',
              status: post.status == PostStatus.idea
                  ? PostStatus.to_shoot
                  : post.status,
              progress: actualProgress,
            );
            DraftedRepository.instance.savePost(updated);
            unawaited(NotificationService.instance.schedulePostReminder(updated));
            return updated;
          }()
        else
          post,
    ];
  }

  /// Creates a new scheduled slot or unscheduled backlog idea with format-aware subtasks.
  void createPost({
    required String title,
    required PlatformType platform,
    required FormatType formatType,
    String? hookPreview,
    bool isBacklog = false,
    DateTime? scheduledAt,
    String? displayTimeLabel,
  }) {
    final nextId = state.isEmpty
        ? 1
        : (state.map((p) => p.id).reduce((a, b) => a > b ? a : b) + 1);

    final now = DateTime.now();
    final newPost = Post(
      id: nextId,
      title: title.trim(),
      platform: platform,
      platforms: [platform],
      formatType: formatType,
      isBacklog: isBacklog,
      scheduledAt: isBacklog
          ? null
          : (scheduledAt ?? DateTime(now.year, now.month, now.day, 19, 30)),
      displayTimeLabel: isBacklog ? null : (displayTimeLabel ?? '7:30 PM'),
      hookPreview: (hookPreview != null && hookPreview.trim().isNotEmpty)
          ? (hookPreview.trim().startsWith('Hook:')
              ? hookPreview.trim()
              : 'Hook: "${hookPreview.trim()}"')
          : 'Hook: "Fresh angle in pre-production..."',
      status: PostStatus.idea,
      backlogStageLabel: isBacklog ? 'Idea' : null,
      progress: 0.0,
      quickChips: formatType == FormatType.short_form
          ? const ['Audio', 'B-Roll']
          : const [],
      subtaskItems: DraftedRepository.instance.getChecklistTemplate(formatType),
    );

    DraftedRepository.instance.savePost(newPost);
    unawaited(NotificationService.instance.schedulePostReminder(newPost));
    state = [...state, newPost];
  }

  /// Toggles a subtask by index on a post and reactively recalculates progress & [PostStatus].
  void toggleSubtask(int postId, int subtaskIndex) {
    state = [
      for (final post in state)
        if (post.id == postId)
          () {
            final updatedSubtasks = List<Subtask>.from(post.subtaskItems);
            if (subtaskIndex >= 0 && subtaskIndex < updatedSubtasks.length) {
              final current = updatedSubtasks[subtaskIndex];
              updatedSubtasks[subtaskIndex] =
                  current.copyWith(isCompleted: !current.isCompleted);
            }
            return _recalculatePostWithSubtasks(post, updatedSubtasks);
          }()
        else
          post,
    ];
  }

  /// Toggles a subtask by its unique [subtaskId].
  void toggleSubtaskById(int postId, int subtaskId) {
    state = [
      for (final post in state)
        if (post.id == postId)
          () {
            final updatedSubtasks = [
              for (final t in post.subtaskItems)
                if (t.id == subtaskId)
                  t.copyWith(isCompleted: !t.isCompleted)
                else
                  t,
            ];
            return _recalculatePostWithSubtasks(post, updatedSubtasks);
          }()
        else
          post,
    ];
  }

  /// Populates a post with 0 subtasks (such as a newly synced Drafty `to_shoot`
  /// post) using the saved `checklist_presets` or default template for its
  /// [FormatType], without prematurely overwriting existing [Post.status] or
  /// [Post.progress] (e.g. `0.25`).
  void populatePresetSubtasksIfEmpty(int postId) {
    state = [
      for (final post in state)
        if (post.id == postId && post.subtaskItems.isEmpty)
          () {
            final template = DraftedRepository.instance
                .getChecklistTemplate(post.formatType);
            final updated = post.copyWith(subtaskItems: template);
            DraftedRepository.instance.savePost(updated);
            return updated;
          }()
        else
          post,
    ];
  }

  /// Dynamically injects template subtasks when the user changes [FormatType].
  void changeFormatType(int postId, FormatType newFormat) {
    state = [
      for (final post in state)
        if (post.id == postId)
          () {
            final injectedSubtasks =
                DraftedRepository.instance.getChecklistTemplate(newFormat);
            final updatedPost = post.copyWith(formatType: newFormat);
            return _recalculatePostWithSubtasks(updatedPost, injectedSubtasks);
          }()
        else
          post,
    ];
  }

  /// Adds a custom subtask with [phase] and [relativeOffsetDays] to [postId].
  void addSubtask(
    int postId, {
    required String title,
    required SubtaskPhase phase,
    int relativeOffsetDays = -1,
  }) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;

    state = [
      for (final post in state)
        if (post.id == postId)
          () {
            final nextSubtaskId = post.subtaskItems.isEmpty
                ? 1
                : (post.subtaskItems
                        .map((t) => t.id)
                        .reduce((a, b) => a > b ? a : b) +
                    1);
            final newSubtask = Subtask(
              id: nextSubtaskId,
              title: trimmed,
              phase: phase,
              isCompleted: false,
              relativeOffsetDays: relativeOffsetDays,
              orderIndex: post.subtaskItems.length,
            );
            final updatedSubtasks = [...post.subtaskItems, newSubtask];
            return _recalculatePostWithSubtasks(post, updatedSubtasks);
          }()
        else
          post,
    ];
  }

  /// Deletes a subtask by [subtaskId] and recalculates progress & [PostStatus].
  void deleteSubtask(int postId, int subtaskId) {
    state = [
      for (final post in state)
        if (post.id == postId)
          () {
            final updatedSubtasks = post.subtaskItems
                .where((t) => t.id != subtaskId)
                .toList();
            return _recalculatePostWithSubtasks(post, updatedSubtasks);
          }()
        else
          post,
    ];
  }

  /// Reorders subtasks within a specific [phase] (or across the post's subtask list).
  void reorderSubtasksInPhase(
    int postId,
    SubtaskPhase phase,
    int oldIndex,
    int newIndex,
  ) {
    state = [
      for (final post in state)
        if (post.id == postId)
          () {
            final phaseTasks = post.subtaskItems
                .where((t) => t.phase == phase)
                .toList();
            if (oldIndex < 0 ||
                oldIndex >= phaseTasks.length ||
                newIndex < 0) {
              return post;
            }
            final adjustedNewIndex =
                newIndex.clamp(0, phaseTasks.length - 1);
            final moved = phaseTasks.removeAt(oldIndex);
            phaseTasks.insert(adjustedNewIndex, moved);

            // Rebuild full subtask list preserving phase order
            final rebuilt = <Subtask>[];
            for (final p in SubtaskPhase.values) {
              if (p == phase) {
                rebuilt.addAll(phaseTasks);
              } else {
                rebuilt.addAll(post.subtaskItems.where((t) => t.phase == p));
              }
            }
            return _recalculatePostWithSubtasks(post, rebuilt);
          }()
        else
          post,
    ];
  }

  /// Updates post metadata, title, platform chips, or scheduled date/time.
  /// When [scheduledAt] changes, all relative subtask due dates automatically shift!
  void updatePostDetails(
    int postId, {
    String? title,
    PlatformType? platform,
    List<PlatformType>? platforms,
    DateTime? scheduledAt,
    String? displayTimeLabel,
    PostStatus? status,
    String? captionText,
    String? hashtags,
    String? externalAssetUrl,
  }) {
    state = [
      for (final post in state)
        if (post.id == postId)
          () {
            final nextScheduledAt = scheduledAt ?? post.scheduledAt;
            final nextTimeLabel = displayTimeLabel ??
                (scheduledAt != null
                    ? DateFormat('h:mm a').format(scheduledAt)
                    : post.displayTimeLabel);

            final updated = post.copyWith(
              title: title ?? post.title,
              platform: platform ?? post.platform,
              platforms: platforms ?? post.platforms,
              scheduledAt: nextScheduledAt,
              isBacklog: scheduledAt != null ? false : post.isBacklog,
              displayTimeLabel: nextTimeLabel,
              status: status ?? post.status,
              captionText: captionText ?? post.captionText,
              hashtags: hashtags ?? post.hashtags,
              externalAssetUrl: externalAssetUrl ?? post.externalAssetUrl,
            );
            DraftedRepository.instance.savePost(updated, syncSubtasks: false);
            if (scheduledAt != null) {
              unawaited(
                NotificationService.instance.schedulePostReminder(updated),
              );
            }
            return updated;
          }()
        else
          post,
    ];
  }

  /// Toggles a target [PlatformType] chip on [postId].
  void togglePlatformOnPost(int postId, PlatformType platform) {
    state = [
      for (final post in state)
        if (post.id == postId)
          () {
            final current = List<PlatformType>.from(post.effectivePlatforms);
            if (current.contains(platform)) {
              if (current.length > 1) {
                current.remove(platform);
              }
            } else {
              current.add(platform);
            }
            final updated = post.copyWith(
              platform: current.first,
              platforms: current,
            );
            DraftedRepository.instance.savePost(updated);
            return updated;
          }()
        else
          post,
    ];
  }

  /// Saves the current checklist structure of [postId] as a reusable preset.
  void savePostChecklistAsPreset(int postId) {
    final post = state.where((p) => p.id == postId).firstOrNull;
    if (post == null) return;
    DraftedRepository.instance
        .saveChecklistPreset(post.formatType, post.subtaskItems);
  }

  /// Marks a post as Published (100% progress, green badge) and cancels alerts.
  void markAsPublished(int postId) {
    state = [
      for (final post in state)
        if (post.id == postId)
          () {
            final completedSubtasks = [
              for (final t in post.subtaskItems) t.copyWith(isCompleted: true),
            ];
            final updated = post.copyWith(
              status: PostStatus.published,
              progress: 1.0,
              subtaskItems: completedSubtasks,
            );
            DraftedRepository.instance.savePost(updated);
            unawaited(
              NotificationService.instance
                  .cancelPostReminder(postId.toString()),
            );
            return updated;
          }()
        else
          post,
    ];
  }

  /// Deletes a post and cancels any pending local posting reminders.
  void deletePost(int postId) {
    state = state.where((p) => p.id != postId).toList();
    DraftedRepository.instance.deletePost(postId);
    unawaited(
      NotificationService.instance.cancelPostReminder(postId.toString()),
    );
  }
}

// ── 7. Filtered Posts for Selected Date ──────────────────────────────────────

@riverpod
List<Post> selectedDatePosts(Ref ref) {
  final selectedDate = ref.watch(selectedDateProvider);
  final allPosts = ref.watch(postsControllerProvider);

  return allPosts
      .where(
        (post) =>
            !post.isBacklog &&
            post.scheduledAt != null &&
            isSameCalendarDay(post.scheduledAt!, selectedDate),
      )
      .toList();
}

// ── 8. Filtered Scheduled Posts for Focused Month (Agenda View) ──────────────

@riverpod
List<Post> focusedMonthPosts(Ref ref) {
  final focusedMonth = ref.watch(focusedMonthProvider);
  final allPosts = ref.watch(postsControllerProvider);

  final list = allPosts
      .where(
        (post) =>
            !post.isBacklog &&
            post.scheduledAt != null &&
            post.scheduledAt!.year == focusedMonth.year &&
            post.scheduledAt!.month == focusedMonth.month,
      )
      .toList();

  list.sort((a, b) => a.scheduledAt!.compareTo(b.scheduledAt!));
  return list;
}

// ── 9. Unscheduled Backlog Items ─────────────────────────────────────────────

@riverpod
List<Post> backlogPosts(Ref ref) {
  final allPosts = ref.watch(postsControllerProvider);
  return allPosts
      .where((post) => post.isBacklog || post.scheduledAt == null)
      .toList();
}

// ── 10. Pipeline Summary Counter ('scheduled', 'ready', 'published') ─────────

@riverpod
PipelineSummary pipelineSummary(Ref ref) {
  final monthPosts = ref.watch(focusedMonthPostsProvider);

  var scheduledCount = 0;
  var readyCount = 0;
  var publishedCount = 0;

  for (final post in monthPosts) {
    switch (post.status) {
      case PostStatus.ready:
        readyCount++;
      case PostStatus.published:
        publishedCount++;
      case PostStatus.idea:
      case PostStatus.to_shoot:
      case PostStatus.editing:
        scheduledCount++;
    }
  }

  return PipelineSummary(
    scheduled: scheduledCount,
    ready: readyCount,
    published: publishedCount,
  );
}

// ── 11. Calendar Cell Platform Indicator Dots ────────────────────────────────

@riverpod
List<PlatformType> calendarDayPlatformDots(Ref ref, DateTime day) {
  final allPosts = ref.watch(postsControllerProvider);
  final dayPosts = allPosts.where(
    (p) =>
        !p.isBacklog &&
        p.scheduledAt != null &&
        isSameCalendarDay(p.scheduledAt!, day),
  );

  final dots = <PlatformType>[];
  for (final post in dayPosts) {
    for (final platform in post.effectivePlatforms) {
      if (!dots.contains(platform)) {
        dots.add(platform);
      }
    }
  }
  return dots;
}

// ── 12. Trend & Holiday Radar Controller (Screen 3) ──────────────────────────

@riverpod
class RadarController extends _$RadarController {
  @override
  List<RadarEvent> build() {
    final sub = DraftedRepository.instance.onChanges.listen((_) {
      state = DraftedRepository.instance.getAllRadarEvents();
    });
    ref.onDispose(sub.cancel);
    final events = DraftedRepository.instance.getAllRadarEvents();
    for (final event in events) {
      if (!event.isConvertedToDraft) {
        unawaited(
          NotificationService.instance
              .scheduleRadarAlert(event, event.defaultLeadDays),
        );
      }
    }
    return events;
  }

  /// Default suggested [PlatformType] for a Radar event [category].
  static PlatformType suggestedPlatformForCategory(String category) {
    return switch (category) {
      'tech' => PlatformType.youtube,
      'retail' => PlatformType.instagram,
      _ => PlatformType.tiktok,
    };
  }

  /// Default suggested [FormatType] for a Radar event [category].
  static FormatType suggestedFormatForCategory(String category) {
    return switch (category) {
      'tech' => FormatType.carousel,
      'retail' => FormatType.brand_deal,
      _ => FormatType.short_form,
    };
  }

  /// Marks all currently unread Radar signals as read so the dock dot clears.
  void markAllRead() {
    if (!state.any((e) => e.isUnread)) return;
    state = [
      for (final event in state)
        if (event.isUnread)
          () {
            final updated = event.copyWith(isUnread: false);
            DraftedRepository.instance.saveRadarEvent(updated);
            return updated;
          }()
        else
          event,
    ];
  }

  /// Converts a [RadarEvent] into a scheduled calendar draft card (RAD-04),
  /// allowing optional caller-selected [platform], [formatType], and [targetTime].
  void convertToDraft(
    int eventId, {
    PlatformType? platform,
    FormatType? formatType,
    TimeOfDay? targetTime,
  }) {
    RadarEvent? target;
    state = [
      for (final event in state)
        if (event.id == eventId)
          () {
            final updated = event.copyWith(
              isConvertedToDraft: true,
              isUnread: false,
            );
            target = updated;
            DraftedRepository.instance.saveRadarEvent(updated);
            unawaited(
              NotificationService.instance.cancelRadarAlert(eventId.toString()),
            );
            return updated;
          }()
        else
          event,
    ];

    if (target != null) {
      final resolvedFormat =
          formatType ?? suggestedFormatForCategory(target!.category);
      final resolvedPlatform =
          platform ?? suggestedPlatformForCategory(target!.category);
      final time = targetTime ?? const TimeOfDay(hour: 15, minute: 0);
      final scheduledDateTime = DateTime(
        target!.date.year,
        target!.date.month,
        target!.date.day,
        time.hour,
        time.minute,
      );

      ref.read(postsControllerProvider.notifier).createPost(
            title: target!.title,
            platform: resolvedPlatform,
            formatType: resolvedFormat,
            hookPreview: target!.description,
            isBacklog: false,
            scheduledAt: scheduledDateTime,
            displayTimeLabel: DateFormat('h:mm a').format(scheduledDateTime),
          );
    }
  }

  /// Adds a custom trend/holiday signal to the local Radar Engine.
  void addCustomEvent({
    required String title,
    required DateTime targetDate,
    required int leadDays,
    required String notes,
    String category = 'tech',
  }) {
    final maxExisting = state.isEmpty
        ? 200
        : state.map((e) => e.id).reduce((a, b) => a > b ? a : b);
    final nextId = maxExisting < 200 ? 201 : maxExisting + 1;

    final normalizedDate =
        DateTime(targetDate.year, targetDate.month, targetDate.day);
    final draft = RadarEvent(
      id: nextId,
      title: title.trim(),
      date: normalizedDate,
      category: category,
      defaultLeadDays: leadDays,
      description: notes.trim().isEmpty
          ? 'Custom strategic angle ready for pre-production capture.'
          : notes.trim(),
      isUnread: false,
      isConvertedToDraft: false,
    );
    final newEvent = draft.copyWith(
      countdownLabel: draft.dynamicCountdownLabel(),
    );

    DraftedRepository.instance.saveRadarEvent(newEvent);
    unawaited(
      NotificationService.instance.scheduleRadarAlert(newEvent, leadDays),
    );
    state = [newEvent, ...state];
  }

  /// Updates an existing Radar signal's title, date, category, lead days, or notes.
  void updateEvent({
    required int id,
    required String title,
    required DateTime targetDate,
    required int leadDays,
    required String notes,
    required String category,
  }) {
    final normalizedDate =
        DateTime(targetDate.year, targetDate.month, targetDate.day);
    state = [
      for (final event in state)
        if (event.id == id)
          () {
            final draft = event.copyWith(
              title: title.trim(),
              date: normalizedDate,
              category: category,
              defaultLeadDays: leadDays,
              description: notes.trim(),
            );
            final updated = draft.copyWith(
              countdownLabel: draft.dynamicCountdownLabel(),
            );
            DraftedRepository.instance.saveRadarEvent(updated);
            unawaited(
              NotificationService.instance
                  .scheduleRadarAlert(updated, leadDays),
            );
            return updated;
          }()
        else
          event,
    ];
  }

  /// Dismisses or deletes a Radar signal and cancels its pending alert.
  void deleteEvent(int eventId) {
    state = state.where((e) => e.id != eventId).toList();
    DraftedRepository.instance.deleteRadarEvent(eventId);
    unawaited(
      NotificationService.instance.cancelRadarAlert(eventId.toString()),
    );
  }

  /// Restores a previously dismissed/deleted Radar signal (used by Undo SnackBar).
  void restoreEvent(RadarEvent event) {
    if (state.any((e) => e.id == event.id)) return;
    DraftedRepository.instance.saveRadarEvent(event);
    if (!event.isConvertedToDraft) {
      unawaited(
        NotificationService.instance
            .scheduleRadarAlert(event, event.defaultLeadDays),
      );
    }
    state = [event, ...state];
  }
}

// ── 13. Calendar Milestone Stickers Controller (CAL-04) ──────────────────────

@riverpod
class MilestoneStickersController extends _$MilestoneStickersController {
  @override
  Map<String, MilestoneStickerType> build() {
    final sub = DraftedRepository.instance.onChanges.listen((_) {
      state = DraftedRepository.instance.getAllMilestoneStickers();
    });
    ref.onDispose(sub.cancel);
    return DraftedRepository.instance.getAllMilestoneStickers();
  }

  /// Assigns or clears a [MilestoneStickerType] on [date].
  void setSticker(DateTime date, MilestoneStickerType? sticker) {
    final key = formatCalendarDateKey(date);
    DraftedRepository.instance.setMilestoneSticker(key, sticker);
    final updated = Map<String, MilestoneStickerType>.from(state);
    if (sticker == null) {
      updated.remove(key);
    } else {
      updated[key] = sticker;
    }
    state = Map<String, MilestoneStickerType>.unmodifiable(updated);
  }
}
