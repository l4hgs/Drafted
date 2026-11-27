import 'package:flutter/foundation.dart';

/// Immutable Holiday & Cultural Trend Radar Event serialized to local JSON
/// cache and Supabase `radar_events`.
///
/// Delivers proactive lead-time alerts (3, 7, 14, or 21 days prior) so creators
/// can script, film, and edit content ahead of cultural moments.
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
  Map<String, dynamic> toJson({String? userId}) => {
        'id': id.toString(),
        if (userId != null) 'user_id': userId,
        'title': title,
        'date': date.toIso8601String(),
        'category': category,
        'default_lead_days': defaultLeadDays,
        'description': description,
        'countdown_label': countdownLabel,
        'is_unread': isUnread,
        'is_converted_to_draft': isConvertedToDraft,
      };

  factory RadarEvent.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final parsedId = rawId is num
        ? rawId.toInt()
        : int.tryParse(rawId?.toString() ?? '') ?? 0;
    final dateRaw = json['date'] as String?;

    final fallbackDate = DateTime.now().add(const Duration(days: 7));

    return RadarEvent(
      id: parsedId,
      title: json['title'] as String? ?? '',
      date: dateRaw != null
          ? (DateTime.tryParse(dateRaw) ?? fallbackDate)
          : fallbackDate,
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
}
