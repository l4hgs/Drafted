import 'package:flutter/foundation.dart';

/// Immutable Holiday & Cultural Trend Radar Event serialized to local JSON
/// cache and Supabase `radar_events`.
///
/// Delivers proactive lead-time alerts (3, 7, 14, or 21 days prior) and
/// dynamically computes remaining days and human-readable countdown labels
/// relative to the current local calendar day.
@immutable
class RadarEvent {
  final int id;
  final String title;
  final DateTime date;
  final String category;
  final int defaultLeadDays;
  final String description;
  final String countdownLabel;
  final bool isUnread;
  final bool isConvertedToDraft;

  const RadarEvent({
    this.id = 0,
    required this.title,
    required this.date,
    required this.category,
    this.defaultLeadDays = 14,
    this.description = '',
    this.countdownLabel = 'In 2 weeks',
    this.isUnread = true,
    this.isConvertedToDraft = false,
  });

  /// Exact calendar days remaining from [from] (defaults to local today) until [date].
  /// Negative values indicate the event date has already passed.
  int daysRemaining({DateTime? from}) {
    final now = from ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    return target.difference(today).inDays;
  }

  /// Live human-readable countdown string computed from [daysRemaining].
  String dynamicCountdownLabel({DateTime? from}) {
    final days = daysRemaining(from: from);
    if (days < 0) return 'Past';
    if (days == 0) return 'Today';
    if (days == 1) return 'Tomorrow';
    if (days < 14) return 'In $days days';
    final weeks = (days / 7).round();
    return weeks == 1 ? 'In 1 week' : 'In $weeks weeks';
  }

  RadarEvent copyWith({
    int? id,
    String? title,
    DateTime? date,
    String? category,
    int? defaultLeadDays,
    String? description,
    String? countdownLabel,
    bool? isUnread,
    bool? isConvertedToDraft,
  }) {
    return RadarEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      date: date ?? this.date,
      category: category ?? this.category,
      defaultLeadDays: defaultLeadDays ?? this.defaultLeadDays,
      description: description ?? this.description,
      countdownLabel: countdownLabel ?? this.countdownLabel,
      isUnread: isUnread ?? this.isUnread,
      isConvertedToDraft: isConvertedToDraft ?? this.isConvertedToDraft,
    );
  }

  /// Serializes to `snake_case` JSON aligned with Supabase `public.radar_events`.
  ///
  /// When [userId] is provided (remote Supabase upsert), scopes `id` as
  /// `'${userId}_$id'` so different authenticated users never collide on the
  /// global `TEXT PRIMARY KEY` (`public.radar_events.id`) and trip RLS.
  Map<String, dynamic> toJson({String? userId}) => {
        'id': userId != null ? '${userId}_$id' : id.toString(),
        if (userId != null) 'user_id': userId,
        'title': title,
        'date': date.toIso8601String(),
        'category': category,
        'default_lead_days': defaultLeadDays,
        'description': description,
        'countdown_label': dynamicCountdownLabel(),
        'is_unread': isUnread,
        'is_converted_to_draft': isConvertedToDraft,
      };

  factory RadarEvent.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final parsedId = rawId is num
        ? rawId.toInt()
        : int.tryParse(rawId?.toString().split('_').last ?? '') ?? 0;
    final dateRaw = json['date'] as String?;

    final now = DateTime.now();
    final fallbackDate = DateTime(now.year, now.month, now.day + 7);
    final parsedDate = _parseWallClockDate(dateRaw) ?? fallbackDate;

    return RadarEvent(
      id: parsedId,
      title: json['title'] as String? ?? '',
      date: parsedDate,
      category: json['category'] as String? ?? 'tech',
      defaultLeadDays:
          ((json['default_lead_days'] ?? json['defaultLeadDays']) as num?)
                  ?.toInt() ??
              14,
      description: json['description'] as String? ?? '',
      countdownLabel:
          (json['countdown_label'] ?? json['countdownLabel']) as String? ??
              'In 2 weeks',
      isUnread: (json['is_unread'] ?? json['isUnread']) as bool? ?? true,
      isConvertedToDraft:
          (json['is_converted_to_draft'] ?? json['isConvertedToDraft'])
                  as bool? ??
              false,
    );
  }

  static DateTime? _parseWallClockDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }
}
