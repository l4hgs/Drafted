import 'package:flutter/foundation.dart';
import '../../domain/enums/content_enums.dart';

export '../../domain/enums/content_enums.dart';

/// Immutable Subtask model serialized to local JSON cache and Supabase `subtasks`.
///
/// Supports format-aware production phases and relative deadline offsets
/// (e.g., `-3` means due 3 days prior to the parent [Post.scheduledAt]).
@immutable
class Subtask {
  final int id;
  final String title;
  final SubtaskPhase phase;
  final bool isCompleted;
  final int relativeOffsetDays;
  final int orderIndex;

  const Subtask({
    this.id = 0,
    required this.title,
    this.phase = SubtaskPhase.pre_prod,
    this.isCompleted = false,
    this.relativeOffsetDays = 0,
    this.orderIndex = 0,
  });

  Subtask copyWith({
    int? id,
    String? title,
    SubtaskPhase? phase,
    bool? isCompleted,
    int? relativeOffsetDays,
    int? orderIndex,
  }) {
    return Subtask(
      id: id ?? this.id,
      title: title ?? this.title,
      phase: phase ?? this.phase,
      isCompleted: isCompleted ?? this.isCompleted,
      relativeOffsetDays: relativeOffsetDays ?? this.relativeOffsetDays,
      orderIndex: orderIndex ?? this.orderIndex,
    );
  }

  /// Serializes to `snake_case` JSON aligned with Supabase `public.subtasks`.
  Map<String, dynamic> toJson({String? postId, String? userId}) => {
        'id': postId != null ? '${postId}_$id' : id.toString(),
        if (postId != null) 'post_id': postId,
        if (userId != null) 'user_id': userId,
        'title': title,
        'phase': phase.name,
        'is_completed': isCompleted,
        'relative_offset_days': relativeOffsetDays,
        'order_index': orderIndex,
      };

  factory Subtask.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final parsedId = rawId is num
        ? rawId.toInt()
        : int.tryParse(rawId?.toString().split('_').last ?? '') ?? 0;

    final phaseName = json['phase'] as String? ?? SubtaskPhase.pre_prod.name;
    final parsedPhase = SubtaskPhase.values.firstWhere(
      (e) => e.name == phaseName,
      orElse: () => SubtaskPhase.pre_prod,
    );

    return Subtask(
      id: parsedId,
      title: json['title'] as String? ?? '',
      phase: parsedPhase,
      isCompleted:
          (json['is_completed'] ?? json['isCompleted']) as bool? ?? false,
      relativeOffsetDays:
          ((json['relative_offset_days'] ?? json['relativeOffsetDays']) as num?)
                  ?.toInt() ??
              0,
      orderIndex:
          ((json['order_index'] ?? json['orderIndex']) as num?)?.toInt() ?? 0,
    );
  }
}
