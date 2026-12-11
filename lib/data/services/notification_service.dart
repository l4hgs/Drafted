import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/post.dart';
import '../models/radar_event.dart';

/// On-device Local Notification Service for **Drafted** (`RAD-03` & `PUB-01`).
///
/// Schedules target-time posting reminders and lead-time Radar alerts without
/// requiring any remote push server or FCM gateway. Gracefully degrades to a
/// safe no-op in headless widget tests or unsupported platforms.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _platformAvailable = false;

  /// Deterministic in-memory audit log of active scheduled notification keys
  /// (useful for diagnostics and unit/widget testing).
  final Set<String> _scheduledPostKeys = {};
  final Set<String> _scheduledRadarKeys = {};

  bool get isInitialized => _initialized;
  bool get isPlatformAvailable => _platformAvailable;
  Set<String> get scheduledPostKeys => Set.unmodifiable(_scheduledPostKeys);
  Set<String> get scheduledRadarKeys => Set.unmodifiable(_scheduledRadarKeys);

  static const _androidChannelId = 'drafted_editorial_alerts';
  static const _androidChannelName = 'Drafted Editorial Alerts';
  static const _androidChannelDescription =
      'Lead-time Trend Radar alerts and scheduled post-time reminders.';

  int _postNotificationId(String postId) =>
      10000 + (postId.hashCode.abs() % 80000);

  int _radarNotificationId(String eventId) =>
      90000 + (eventId.hashCode.abs() % 80000);

  void _configureLocalTimeZone() {
    try {
      tz.initializeTimeZones();
      final now = DateTime.now();
      final offsetMs = now.timeZoneOffset.inMilliseconds;
      final nowMs = now.millisecondsSinceEpoch;
      tz.Location? matched;
      for (final entry in tz.timeZoneDatabase.locations.entries) {
        if (entry.value.timeZone(nowMs).offset == offsetMs) {
          matched = entry.value;
          if (!entry.key.startsWith('Etc/')) break;
        }
      }
      if (matched != null) {
        tz.setLocalLocation(matched);
      }
    } catch (_) {
      // Safe fallback to default tz.local if timezone DB lookup fails.
    }
  }

  /// Initializes timezone database and native local notification channels.
  Future<void> initialize({bool enablePlatform = true}) async {
    if (_initialized) return;

    _configureLocalTimeZone();

    if (enablePlatform && !kIsWeb) {
      try {
        const androidInit =
            AndroidInitializationSettings('@mipmap/ic_launcher');
        const darwinInit = DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );
        const initSettings = InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
          macOS: darwinInit,
        );
        await _plugin.initialize(initSettings);
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.requestNotificationsPermission();
        _platformAvailable = true;
      } catch (_) {
        // Headless test runner or platform without notification channel support.
        _platformAvailable = false;
      }
    }

    _initialized = true;
  }

  NotificationDetails _buildDetails() {
    const androidDetails = AndroidNotificationDetails(
      _androidChannelId,
      _androidChannelName,
      channelDescription: _androidChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return const NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );
  }

  /// Schedules an on-device alert at [post.scheduledAt] (`PUB-01`).
  ///
  /// Skips scheduling if the post is in backlog, already published, or in the past.
  Future<void> schedulePostReminder(Post post) async {
    final postId = post.id.toString();
    final scheduledAt = post.scheduledAt;

    if (post.isBacklog ||
        post.status == PostStatus.published ||
        scheduledAt == null ||
        !scheduledAt.isAfter(DateTime.now())) {
      await cancelPostReminder(postId);
      return;
    }

    _scheduledPostKeys.add(postId);
    if (!_platformAvailable) return;

    try {
      final tzDate = tz.TZDateTime.from(scheduledAt, tz.local);
      await _plugin.zonedSchedule(
        _postNotificationId(postId),
        'Time to post: ${post.title}',
        '${post.platform.badgeLabel} • Tap to open Publish Bridge and copy your caption.',
        tzDate,
        _buildDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {
      // Safe no-op if OS permissions or platform channels are unavailable.
    }
  }

  /// Cancels any pending posting reminder for [postId].
  Future<void> cancelPostReminder(String postId) async {
    _scheduledPostKeys.remove(postId);
    if (!_platformAvailable) return;

    try {
      await _plugin.cancel(_postNotificationId(postId));
    } catch (_) {}
  }

  /// Schedules a proactive lead-time Radar alert [leadDays] before [event.date] (`RAD-03`).
  Future<void> scheduleRadarAlert(RadarEvent event, int leadDays) async {
    final eventId = event.id.toString();
    if (event.isConvertedToDraft) {
      await cancelRadarAlert(eventId);
      return;
    }

    final triggerDate = DateTime(
      event.date.year,
      event.date.month,
      event.date.day - leadDays,
      9,
      0,
    );
    if (!triggerDate.isAfter(DateTime.now())) {
      return;
    }

    _scheduledRadarKeys.add(eventId);
    if (!_platformAvailable) return;

    try {
      final tzDate = tz.TZDateTime.from(triggerDate, tz.local);
      await _plugin.zonedSchedule(
        _radarNotificationId(eventId),
        'Trend Radar Alert',
        '${event.title} is in $leadDays days — tap to plan',
        tzDate,
        _buildDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {}
  }

  /// Cancels a pending Radar alert for [eventId].
  Future<void> cancelRadarAlert(String eventId) async {
    _scheduledRadarKeys.remove(eventId);
    if (!_platformAvailable) return;

    try {
      await _plugin.cancel(_radarNotificationId(eventId));
    } catch (_) {}
  }
}
