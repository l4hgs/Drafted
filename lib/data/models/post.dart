import 'package:flutter/foundation.dart';
import 'subtask.dart';

export '../../domain/enums/content_enums.dart';

/// Immutable Post model serialized to local JSON cache and Supabase `posts`.
///
/// Represents both scheduled calendar content slots and unscheduled backlog
/// ideas in the staging tray.
@immutable
class Post {
  final int id;
  final String title;
  final PlatformType platform;
  final List<PlatformType> platforms;
  final FormatType formatType;
  final DateTime? scheduledAt;
  final bool isBacklog;
  final PostStatus status;
  final String? displayTimeLabel;
  final String? hookPreview;
  final double progress;
  final List<String> quickChips;
  final String? backlogStageLabel;
  final String? captionText;
  final String? hashtags;
  final String? externalAssetUrl;
  final bool isPushedToDrafted;
  final List<Subtask> subtaskItems;

  /// Returns `true` if [id] falls within Drafty's deterministic 12-digit
  /// numeric ID range (`100000000000`–`999999999999`).
  static bool isDraftyPostId(int id) =>
      id >= 100000000000 && id <= 999999999999;

  Post({
    this.id = 0,
    required this.title,
    required this.platform,
    List<PlatformType>? platforms,
    required this.formatType,
    this.scheduledAt,
    this.isBacklog = false,
    this.status = PostStatus.idea,
    this.displayTimeLabel,
    this.hookPreview,
    this.progress = 0.0,
    this.quickChips = const [],
    this.backlogStageLabel,
    this.captionText,
    this.hashtags,
    this.externalAssetUrl,
    bool isPushedToDrafted = false,
    this.subtaskItems = const [],
  })  : platforms = List<PlatformType>.unmodifiable(platforms ?? [platform]),
        isPushedToDrafted = isPushedToDrafted || isDraftyPostId(id);

  /// Effective list of platforms to display as pills/dots.
  List<PlatformType> get effectivePlatforms =>
      platforms.isNotEmpty ? platforms : [platform];

  Post copyWith({
    int? id,
    String? title,
    PlatformType? platform,
    List<PlatformType>? platforms,
    FormatType? formatType,
    DateTime? scheduledAt,
    bool? isBacklog,
    PostStatus? status,
    String? displayTimeLabel,
    String? hookPreview,
    double? progress,
    List<String>? quickChips,
    String? backlogStageLabel,
    String? captionText,
    String? hashtags,
    String? externalAssetUrl,
    bool? isPushedToDrafted,
    List<Subtask>? subtaskItems,
  }) {
    return Post(
      id: id ?? this.id,
      title: title ?? this.title,
      platform: platform ?? this.platform,
      platforms: platforms ?? List<PlatformType>.from(this.platforms),
      formatType: formatType ?? this.formatType,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      isBacklog: isBacklog ?? this.isBacklog,
      status: status ?? this.status,
      displayTimeLabel: displayTimeLabel ?? this.displayTimeLabel,
      hookPreview: hookPreview ?? this.hookPreview,
      progress: progress ?? this.progress,
      quickChips: quickChips ?? List<String>.from(this.quickChips),
      backlogStageLabel: backlogStageLabel ?? this.backlogStageLabel,
      captionText: captionText ?? this.captionText,
      hashtags: hashtags ?? this.hashtags,
      externalAssetUrl: externalAssetUrl ?? this.externalAssetUrl,
      isPushedToDrafted: isPushedToDrafted ?? this.isPushedToDrafted,
      subtaskItems: subtaskItems ?? List<Subtask>.from(this.subtaskItems),
    );
  }

  /// Serializes to `snake_case` JSON aligned with Supabase `public.posts`.
  /// When [includeSubtasks] is `false`, omits nested subtasks for flat table upsert.
  Map<String, dynamic> toJson({
    String? userId,
    bool includeSubtasks = true,
  }) =>
      {
        'id': id.toString(),
        if (userId != null) 'user_id': userId,
        'title': title,
        'platform': platform.name,
        'platforms': platforms.map((e) => e.name).toList(),
        'format_type': formatType.name,
        'scheduled_at': scheduledAt?.toIso8601String(),
        'is_backlog': isBacklog,
        'status': status.name,
        'display_time_label': displayTimeLabel,
        'hook_preview': hookPreview,
        'progress': progress,
        'quick_chips': quickChips,
        'backlog_stage_label': backlogStageLabel,
        'caption_text': captionText,
        'hashtags': hashtags,
        'external_asset_url': externalAssetUrl,
        if (includeSubtasks) 'is_pushed_to_drafted': isPushedToDrafted,
        if (includeSubtasks)
          'subtasks': subtaskItems.map((t) => t.toJson()).toList(),
      };

  factory Post.fromJson(
    Map<String, dynamic> json, {
    List<Subtask>? overrideSubtasks,
  }) {
    final rawId = json['id'];
    final parsedId = _parsePostId(rawId);

    final platformName = json['platform'] as String? ?? PlatformType.tiktok.name;
    final primaryPlatform = PlatformType.values.firstWhere(
      (e) => e.name == platformName,
      orElse: () => PlatformType.tiktok,
    );

    final rawPlatforms = (json['platforms'] as List<dynamic>?) ?? const [];
    final parsedPlatforms = rawPlatforms
        .whereType<String>()
        .map(
          (name) => PlatformType.values.firstWhere(
            (e) => e.name == name,
            orElse: () => primaryPlatform,
          ),
        )
        .toList();

    final formatName =
        (json['format_type'] ?? json['formatType']) as String? ??
            FormatType.short_form.name;
    final parsedFormat = FormatType.values.firstWhere(
      (e) => e.name == formatName,
      orElse: () => FormatType.short_form,
    );

    final statusName = json['status'] as String? ?? PostStatus.idea.name;
    final parsedStatus = PostStatus.values.firstWhere(
      (e) => e.name == statusName,
      orElse: () => PostStatus.idea,
    );

    final scheduledRaw =
        (json['scheduled_at'] ?? json['scheduledAt']) as String?;
    final parsedScheduledAt = _parseWallClockDateTime(scheduledRaw);

    final rawSubtasks =
        (json['subtasks'] ?? json['subtaskItems']) as List<dynamic>? ?? const [];

    // Always create a mutable copy before sorting so passing `const []`
    // for posts with 0 remote subtasks never throws UnsupportedError.
    final parsedSubtasks = overrideSubtasks != null
        ? List<Subtask>.from(overrideSubtasks)
        : rawSubtasks
            .whereType<Map<String, dynamic>>()
            .map(Subtask.fromJson)
            .toList();
    parsedSubtasks.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));

    return Post(
      id: parsedId,
      title: json['title'] as String? ?? '',
      platform: primaryPlatform,
      platforms: parsedPlatforms.isEmpty ? [primaryPlatform] : parsedPlatforms,
      formatType: parsedFormat,
      scheduledAt: parsedScheduledAt,
      isBacklog: (json['is_backlog'] ?? json['isBacklog']) as bool? ?? false,
      status: parsedStatus,
      displayTimeLabel:
          (json['display_time_label'] ?? json['displayTimeLabel']) as String?,
      hookPreview: (json['hook_preview'] ?? json['hookPreview']) as String?,
      progress: (json['progress'] as num?)?.toDouble() ?? 0.0,
      quickChips: ((json['quick_chips'] ?? json['quickChips']) as List<dynamic>? ??
              const [])
          .whereType<String>()
          .toList(),
      backlogStageLabel:
          (json['backlog_stage_label'] ?? json['backlogStageLabel']) as String?,
      captionText: (json['caption_text'] ?? json['captionText']) as String?,
      hashtags: json['hashtags'] as String?,
      externalAssetUrl:
          (json['external_asset_url'] ?? json['externalAssetUrl']) as String?,
      isPushedToDrafted:
          (json['is_pushed_to_drafted'] ?? json['isPushedToDrafted']) as bool? ??
              false,
      subtaskItems: parsedSubtasks,
    );
  }

  /// Parses integer, 12-digit numeric strings from Drafty (e.g. '336988778104'),
  /// or falls back to a deterministic positive integer hash for non-numeric IDs.
  static int _parsePostId(dynamic rawId) {
    if (rawId is int) return rawId;
    if (rawId is num) return rawId.toInt();
    final str = rawId?.toString().trim() ?? '';
    if (str.isEmpty) return 0;
    final parsed = int.tryParse(str);
    if (parsed != null) return parsed;
    return str.hashCode & 0x7FFFFFFF;
  }

  /// Normalizes ISO-8601 `timestamptz` strings (such as Drafty's
  /// `2026-11-30T18:00:00+00:00`) into local wall-clock [DateTime] components
  /// so calendar day matching (`isSameCalendarDay`) and `focusedMonthPosts`
  /// always place posts on their exact scheduled day across all timezones.
  static DateTime? _parseWallClockDateTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return null;
    return DateTime(
      parsed.year,
      parsed.month,
      parsed.day,
      parsed.hour,
      parsed.minute,
      parsed.second,
    );
  }
}
