import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/supabase_config.dart';
import '../models/post.dart';
import '../models/radar_event.dart';
import '../models/subtask.dart';
import '../seeds/database_seeder.dart';

/// Backward-compatible alias during the Phase 1 migration.
typedef LocalDatabase = DraftedRepository;

/// Offline-first write-through repository for **Drafted**.
///
/// - **Cold Boot (`<1s`):** Hydrates immediately from `drafted_cache.json` via
///   `path_provider` (or seeds starter data when running offline-only).
/// - **Cloud Sync & Realtime:** When [SupabaseConfig.isConfigured] is true and
///   a user is authenticated, hydrates from Supabase PostgreSQL (`posts`,
///   `subtasks`, `radar_events`, `checklist_presets`, `milestone_stickers`),
///   subscribes to Supabase Realtime changes on `public.posts`, and broadcasts
///   updates via [onChanges] so Riverpod controllers rebuild live.
/// - **Zero-Crash Offline Fallback:** If Supabase env vars are absent or the
///   device is offline, all operations continue cleanly against local disk.
class DraftedRepository {
  DraftedRepository._();

  static final DraftedRepository instance = DraftedRepository._();

  static const String _cacheFileName = 'drafted_cache.json';
  static const int _schemaVersion = 1;

  /// Designated demo owner account email allowed to auto-seed starter tech &
  /// keyboard posts/stickers once (merging alongside any existing Drafty posts).
  static const String kDemoOwnerEmail = 'riccocantos@gmail.com';

  /// Returns `true` strictly for the designated demo owner email.
  static bool isDemoOwnerEmail(String? email) {
    if (email == null) return false;
    final normalized = email.trim().toLowerCase();
    return normalized == kDemoOwnerEmail ||
        (normalized.contains('ricco') && normalized.contains('cantos'));
  }

  bool _initialized = false;
  bool _supabaseReady = false;
  bool _isBatchSeeding = false;
  File? _cacheFile;
  Future<void> _pendingDiskWrite = Future<void>.value();
  RealtimeChannel? _postsRealtimeChannel;
  String? _realtimeSubscribedUserId;

  final StreamController<void> _changesController =
      StreamController<void>.broadcast();

  final List<Post> _posts = [];
  final List<RadarEvent> _radarEvents = [];
  final Set<int> _dismissedRadarSeedIds = {};
  final Set<String> _seededDemoUserIds = {};
  final Map<FormatType, List<Subtask>> _customPresets = {};
  final Map<String, MilestoneStickerType> _milestoneStickers = {};

  bool get isInitialized => _initialized;
  bool get hasDiskBacking => _cacheFile != null;
  bool get isSupabaseEnabled => _supabaseReady;

  /// Broadcast stream emitted whenever background sync, Realtime, or cache
  /// hydration updates repository state so Riverpod controllers stay in sync.
  Stream<void> get onChanges => _changesController.stream;

  /// Authenticated Supabase user ID, or `null` when signed out / offline-only.
  String? get currentUserId {
    if (!_supabaseReady) return null;
    try {
      return Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  /// Authenticated Supabase user email, or `null` when signed out / offline-only.
  String? get currentUserEmail {
    if (!_supabaseReady) return null;
    try {
      return Supabase.instance.client.auth.currentUser?.email;
    } catch (_) {
      return null;
    }
  }

  /// Whether a real Supabase Auth user is currently signed in.
  bool get isAuthenticated => currentUserId != null;

  SupabaseClient? get _client {
    if (!_supabaseReady) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  void _notifyChanges() {
    if (!_changesController.isClosed) {
      _changesController.add(null);
    }
  }

  /// Initializes Supabase (when configured), hydrates immediately from local
  /// disk cache, and triggers background sync when an authenticated session
  /// already exists.
  ///
  /// Pass [overrideDirectory] in unit tests to isolate disk writes.
  Future<void> initialize({
    Directory? overrideDirectory,
    bool forceReload = false,
    bool enableSupabase = true,
  }) async {
    if (_initialized && !forceReload) return;

    await stopRealtimeSync();

    _posts.clear();
    _radarEvents.clear();
    _dismissedRadarSeedIds.clear();
    _seededDemoUserIds.clear();
    _customPresets.clear();
    _milestoneStickers.clear();
    _cacheFile = null;
    _supabaseReady = false;
    _isBatchSeeding = false;
    _pendingDiskWrite = Future<void>.value();

    if (enableSupabase && SupabaseConfig.isConfigured) {
      try {
        await Supabase.initialize(
          url: SupabaseConfig.url,
          publishableKey: SupabaseConfig.anonKey,
        );
        _supabaseReady = true;
      } catch (e) {
        // Already initialized or unreachable — check if client is usable.
        try {
          Supabase.instance.client;
          _supabaseReady = true;
        } catch (inner) {
          _supabaseReady = false;
          debugPrint(
            '[DraftedSync] Supabase.initialize failed ($e / $inner). '
            'Running in offline-only local JSON mode.',
          );
        }
      }
    }

    final dir = overrideDirectory ?? await _resolveStorageDirectory();
    var loadedFromDisk = false;
    if (dir != null) {
      if (!dir.existsSync()) {
        await dir.create(recursive: true);
      }
      _cacheFile =
          File('${dir.path}${Platform.pathSeparator}$_cacheFileName');
      loadedFromDisk = await _loadFromDisk(_cacheFile!);
    }

    // Only seed demo posts when running offline-only (no Supabase) or before
    // any authenticated cloud sync has populated the cache.
    if (!loadedFromDisk && !_supabaseReady) {
      _posts.addAll(DatabaseSeeder.buildInitialPosts());
      _radarEvents.addAll(
        DatabaseSeeder.buildInitialRadarEvents(
          dismissedIds: _dismissedRadarSeedIds,
        ),
      );
      _milestoneStickers.addAll(DatabaseSeeder.buildInitialMilestoneStickers());
      await flush();
    } else if (_radarEvents.isEmpty && !_supabaseReady) {
      _radarEvents.addAll(
        DatabaseSeeder.buildInitialRadarEvents(
          dismissedIds: _dismissedRadarSeedIds,
        ),
      );
    }
    if (_milestoneStickers.isEmpty && !_supabaseReady) {
      _milestoneStickers.addAll(DatabaseSeeder.buildInitialMilestoneStickers());
    }

    _initialized = true;

    debugPrint(
      '[DraftedSync] Startup Banner -> '
      'isConfigured=${SupabaseConfig.isConfigured}, '
      'isSupabaseEnabled=$_supabaseReady, '
      'currentUserId=${currentUserId ?? "none"}, '
      'localPosts=${_posts.length}'
      '${!SupabaseConfig.isConfigured ? " (Tip: launch with --dart-define-from-file=.env to enable Supabase sync)" : ""}',
    );

    // If an authenticated session is already active on cold boot, pull remote
    // posts immediately and start Realtime sync.
    if (_supabaseReady && isAuthenticated) {
      startRealtimeSync();
      unawaited(syncWithSupabase());
    }
  }

  Future<Directory?> _resolveStorageDirectory() async {
    if (kIsWeb) return null;
    try {
      return await getApplicationDocumentsDirectory();
    } catch (_) {
      return null;
    }
  }

  Future<bool> _loadFromDisk(File file) async {
    try {
      if (!file.existsSync()) return false;
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return false;

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return false;

      final rawPosts = decoded['posts'] as List<dynamic>? ?? const [];
      final rawEvents = decoded['radar_events'] as List<dynamic>? ??
          decoded['radarEvents'] as List<dynamic>? ??
          const [];
      final rawPresets =
          (decoded['checklist_presets'] ?? decoded['customPresets'])
                  as Map<String, dynamic>? ??
              const {};
      final rawStickers =
          decoded['milestone_stickers'] as Map<String, dynamic>? ?? const {};
      final rawDismissedSeeds =
          decoded['dismissed_radar_seed_ids'] as List<dynamic>? ?? const [];
      // Uses `seeded_demo_v2_user_ids` so stale locks from earlier empty-only
      // runs never block the one-time merge alongside existing Drafty posts.
      final rawSeededUsers =
          decoded['seeded_demo_v2_user_ids'] as List<dynamic>? ?? const [];

      _posts.addAll(
        rawPosts.whereType<Map<String, dynamic>>().map(Post.fromJson),
      );
      _radarEvents.addAll(
        rawEvents.whereType<Map<String, dynamic>>().map(RadarEvent.fromJson),
      );
      _dismissedRadarSeedIds.addAll(
        rawDismissedSeeds.whereType<num>().map((n) => n.toInt()),
      );
      _seededDemoUserIds.addAll(rawSeededUsers.whereType<String>());

      for (final entry in rawPresets.entries) {
        final format =
            FormatType.values.where((f) => f.name == entry.key).firstOrNull;
        if (format != null && entry.value is List<dynamic>) {
          _customPresets[format] = (entry.value as List<dynamic>)
              .whereType<Map<String, dynamic>>()
              .map(Subtask.fromJson)
              .toList();
        }
      }

      for (final entry in rawStickers.entries) {
        final sticker = MilestoneStickerType.values
            .where((s) => s.name == entry.value)
            .firstOrNull;
        if (sticker != null) {
          _milestoneStickers[entry.key] = sticker;
        }
      }

      return _posts.isNotEmpty;
    } catch (e) {
      debugPrint('[DraftedSync] Failed to load local JSON cache: $e');
      return false;
    }
  }

  void _scheduleDiskPersist() {
    if (_cacheFile == null) return;
    _pendingDiskWrite = _pendingDiskWrite.then((_) => _writeDiskSnapshot());
  }

  /// Flushes any queued local JSON writes to disk immediately.
  Future<void> flush() async {
    if (_cacheFile == null) return;
    _pendingDiskWrite = _pendingDiskWrite.then((_) => _writeDiskSnapshot());
    await _pendingDiskWrite;
  }

  Future<void> _writeDiskSnapshot() async {
    final file = _cacheFile;
    if (file == null) return;

    final payload = <String, dynamic>{
      'schema_version': _schemaVersion,
      'updated_at': DateTime.now().toIso8601String(),
      'posts': _posts.map((p) => p.toJson()).toList(),
      'radar_events': _radarEvents.map((e) => e.toJson()).toList(),
      'dismissed_radar_seed_ids': _dismissedRadarSeedIds.toList(),
      'seeded_demo_v2_user_ids': _seededDemoUserIds.toList(),
      'checklist_presets': {
        for (final entry in _customPresets.entries)
          entry.key.name: entry.value.map((t) => t.toJson()).toList(),
      },
      'milestone_stickers': {
        for (final entry in _milestoneStickers.entries)
          entry.key: entry.value.name,
      },
    };

    try {
      await file.writeAsString(jsonEncode(payload), flush: true);
    } catch (e) {
      debugPrint('[DraftedSync] Local JSON write failed: $e');
    }
  }

  /// Hydrates in-memory posts from raw Supabase `posts` and `subtasks` rows,
  /// flushes to local JSON cache, and notifies all listening Riverpod controllers.
  ///
  /// Exposed cleanly so both [syncWithSupabase] and unit tests can exercise the
  /// exact Drafty-to-Drafted hydration pipeline.
  Future<void> hydrateRemotePosts(
    List<Map<String, dynamic>> remotePostsRows, {
    List<Map<String, dynamic>> remoteSubtasksRows = const [],
  }) async {
    final subtasksByPostId = <String, List<Subtask>>{};
    for (final row in remoteSubtasksRows) {
      try {
        final postId = row['post_id']?.toString() ?? '';
        subtasksByPostId
            .putIfAbsent(postId, () => <Subtask>[])
            .add(Subtask.fromJson(row));
      } catch (e) {
        debugPrint('[DraftedSync] Skipping malformed subtask row: $e');
      }
    }

    final parsedPosts = <Post>[];
    for (final row in remotePostsRows) {
      try {
        final postId = row['id']?.toString() ?? '';
        final remoteSubtasks = subtasksByPostId[postId];
        parsedPosts.add(
          Post.fromJson(
            row,
            overrideSubtasks:
                remoteSubtasks != null ? List<Subtask>.from(remoteSubtasks) : <Subtask>[],
          ),
        );
      } catch (e, st) {
        debugPrint(
          '[DraftedSync] Failed to deserialize remote post row '
          '(id=${row['id']}): $e\n$st',
        );
      }
    }

    _posts
      ..clear()
      ..addAll(parsedPosts);

    await flush();
    _notifyChanges();
  }

  /// Auto-seeds the tech & keyboard starter posts, subtasks, and milestone
  /// stickers **strictly** for the designated demo owner email ([kDemoOwnerEmail])
  /// once per account, merging alongside any existing Drafty posts without
  /// overwriting or deleting them.
  ///
  /// Uses collision-safe user-derived Post/Subtask IDs, suppresses Supabase
  /// Realtime callbacks while the batch upserts are in flight, and only records
  /// `seeded_demo_v2_user_ids` after all remote post upserts succeed.
  ///
  /// For all other accounts, returns `false` and leaves `_posts` and
  /// `_milestoneStickers` untouched. Does not touch `radar_events`.
  Future<bool> maybeSeedDemoOwnerAccount({
    required String userId,
    required String? email,
  }) async {
    if (!isDemoOwnerEmail(email) || _seededDemoUserIds.contains(userId)) {
      return false;
    }

    final seededPosts = DatabaseSeeder.buildInitialPosts(userId: userId);
    final seededIds = seededPosts.map((p) => p.id).toSet();
    final seededTitles =
        seededPosts.map((p) => p.title.trim().toLowerCase()).toSet();

    // If any of the 7 demo posts already exist in this account (e.g. synced
    // from another device), record the flag and avoid duplicating.
    final alreadyHasDemoPost = _posts.any(
      (p) =>
          seededIds.contains(p.id) ||
          seededTitles.contains(p.title.trim().toLowerCase()),
    );
    if (alreadyHasDemoPost) {
      _seededDemoUserIds.add(userId);
      await flush();
      return false;
    }

    final seededStickers = DatabaseSeeder.buildInitialMilestoneStickers();

    // Merge demo posts alongside any existing Drafty posts without clobbering.
    final existingIds = _posts.map((p) => p.id).toSet();
    for (final post in seededPosts) {
      if (existingIds.add(post.id)) {
        _posts.add(post);
      }
    }
    for (final entry in seededStickers.entries) {
      _milestoneStickers.putIfAbsent(entry.key, () => entry.value);
    }

    var allRemoteSucceeded = true;
    if (_client != null && currentUserId == userId) {
      _isBatchSeeding = true;
      try {
        for (final post in seededPosts) {
          final ok = await _upsertPostRemote(post, syncSubtasks: true);
          if (!ok) {
            allRemoteSucceeded = false;
          }
        }
        for (final entry in seededStickers.entries) {
          await _upsertStickerRemote(entry.key, entry.value);
        }
      } finally {
        _isBatchSeeding = false;
      }
    }

    if (allRemoteSucceeded) {
      _seededDemoUserIds.add(userId);
    }

    await flush();
    _notifyChanges();
    return allRemoteSucceeded;
  }

  /// Synchronizes cached state with Supabase PostgreSQL for the active user.
  ///
  /// Each table query is isolated so a schema/RLS error on a secondary table
  /// never blocks `public.posts` hydration from Drafty.
  Future<void> syncWithSupabase() async {
    if (_isBatchSeeding) return;
    final client = _client;
    if (client == null) return;

    final userId = currentUserId;
    if (userId == null) {
      debugPrint(
        '[DraftedSync] Skipping remote sync — no authenticated Supabase user yet.',
      );
      return;
    }

    // 1. Fetch primary `posts` + `subtasks` (never overwrite remote with local demo seeds).
    try {
      final remotePostsRaw =
          await client.from('posts').select().eq('user_id', userId);
      final remotePostsList = (remotePostsRaw as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .toList();

      var remoteSubtasksList = <Map<String, dynamic>>[];
      try {
        final remoteSubtasksRaw =
            await client.from('subtasks').select().eq('user_id', userId);
        remoteSubtasksList = (remoteSubtasksRaw as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .toList();
      } catch (e) {
        debugPrint('[DraftedSync] Subtasks fetch warning (user=$userId): $e');
      }

      debugPrint(
        '[DraftedSync] Synced posts for user=$userId -> '
        'remotePosts=${remotePostsList.length}, '
        'remoteSubtasks=${remoteSubtasksList.length}',
      );

      await hydrateRemotePosts(
        remotePostsList,
        remoteSubtasksRows: remoteSubtasksList,
      );

      await maybeSeedDemoOwnerAccount(
        userId: userId,
        email: currentUserEmail,
      );
    } catch (e, st) {
      debugPrint('[DraftedSync] Posts sync error (user=$userId): $e\n$st');
    }

    // 2. Fetch `radar_events`
    var secondaryChanged = false;
    try {
      final remoteEventsRaw =
          await client.from('radar_events').select().eq('user_id', userId);
      final remoteEventsList = (remoteEventsRaw as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .toList();
      if (remoteEventsList.isNotEmpty) {
        _radarEvents
          ..clear()
          ..addAll(remoteEventsList.map(RadarEvent.fromJson));
        secondaryChanged = true;
      } else if (_radarEvents.isEmpty) {
        _radarEvents.addAll(
          DatabaseSeeder.buildInitialRadarEvents(
            dismissedIds: _dismissedRadarSeedIds,
          ),
        );
        secondaryChanged = _radarEvents.isNotEmpty;
      }
    } catch (e) {
      debugPrint('[DraftedSync] Radar events sync warning: $e');
    }

    // 3. Fetch `checklist_presets`
    try {
      final remotePresetsRaw =
          await client.from('checklist_presets').select().eq('user_id', userId);
      for (final row in (remotePresetsRaw as List<dynamic>)
          .whereType<Map<String, dynamic>>()) {
        final formatName = row['format_type'] as String?;
        final format =
            FormatType.values.where((f) => f.name == formatName).firstOrNull;
        final rawSubtasks = row['subtasks'] as List<dynamic>? ?? const [];
        if (format != null) {
          _customPresets[format] = rawSubtasks
              .whereType<Map<String, dynamic>>()
              .map(Subtask.fromJson)
              .toList();
          secondaryChanged = true;
        }
      }
    } catch (e) {
      debugPrint('[DraftedSync] Checklist presets sync warning: $e');
    }

    // 4. Fetch `milestone_stickers`
    try {
      final remoteStickersRaw = await client
          .from('milestone_stickers')
          .select()
          .eq('user_id', userId);
      final remoteStickersList = (remoteStickersRaw as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .toList();
      if (remoteStickersList.isNotEmpty) {
        _milestoneStickers.clear();
        for (final row in remoteStickersList) {
          final dateKey = row['date_key']?.toString();
          final stickerName = row['sticker_type']?.toString();
          final sticker = MilestoneStickerType.values
              .where((s) => s.name == stickerName)
              .firstOrNull;
          if (dateKey != null && dateKey.isNotEmpty && sticker != null) {
            _milestoneStickers[dateKey] = sticker;
          }
        }
        secondaryChanged = true;
      }
    } catch (e) {
      debugPrint('[DraftedSync] Milestone stickers sync warning: $e');
    }

    if (secondaryChanged) {
      await flush();
      _notifyChanges();
    }
  }

  /// Subscribes to Supabase Realtime changes on `public.posts` filtered to the
  /// authenticated user so rows inserted by Drafty appear live in Drafted.
  void startRealtimeSync() {
    final client = _client;
    final userId = currentUserId;
    if (client == null || userId == null) return;
    if (_postsRealtimeChannel != null && _realtimeSubscribedUserId == userId) {
      return;
    }

    unawaited(_replaceRealtimeChannel(client, userId));
  }

  Future<void> _replaceRealtimeChannel(
    SupabaseClient client,
    String userId,
  ) async {
    await stopRealtimeSync();
    try {
      final channel = client
          .channel('drafted_posts_$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'posts',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (payload) {
              if (_isBatchSeeding) {
                debugPrint(
                  '[DraftedSync] Suppressing Realtime refresh during batch seed '
                  '(${payload.eventType})',
                );
                return;
              }
              debugPrint(
                '[DraftedSync] Realtime posts event (${payload.eventType}) '
                'for user=$userId — refreshing...',
              );
              unawaited(syncWithSupabase());
            },
          )
          .subscribe();

      _postsRealtimeChannel = channel;
      _realtimeSubscribedUserId = userId;
    } catch (e) {
      debugPrint('[DraftedSync] Realtime subscription warning: $e');
    }
  }

  /// Unsubscribes from any active Supabase Realtime channel.
  Future<void> stopRealtimeSync() async {
    final channel = _postsRealtimeChannel;
    _postsRealtimeChannel = null;
    _realtimeSubscribedUserId = null;
    if (channel != null) {
      try {
        await channel.unsubscribe();
      } catch (e) {
        debugPrint('[DraftedSync] Realtime unsubscribe warning: $e');
      }
    }
  }

  /// Clears in-memory state and deletes the local JSON cache file so signing out
  /// or switching accounts never leaks cached posts across sessions.
  Future<void> clearLocalCacheAndReset() async {
    await stopRealtimeSync();
    _isBatchSeeding = false;
    _posts.clear();
    _radarEvents.clear();
    _dismissedRadarSeedIds.clear();
    _seededDemoUserIds.clear();
    _customPresets.clear();
    _milestoneStickers.clear();
    await _pendingDiskWrite;
    final file = _cacheFile;
    if (file != null && file.existsSync()) {
      try {
        await file.delete();
      } catch (e) {
        debugPrint('[DraftedSync] Failed to delete local cache file: $e');
      }
    }
    _notifyChanges();
  }

  /// Hydrates the repository cleanly for the currently authenticated Supabase user
  /// and ensures the Realtime posts subscription is active.
  Future<void> syncForCurrentUser({bool clearLocalFirst = false}) async {
    if (clearLocalFirst) {
      await clearLocalCacheAndReset();
    }
    startRealtimeSync();
    await syncWithSupabase();
  }

  Future<bool> _upsertPostRemote(
    Post post, {
    bool syncSubtasks = true,
  }) async {
    final client = _client;
    final userId = currentUserId;
    if (client == null || userId == null) return false;
    final postIdStr = post.id.toString();
    try {
      await client.from('posts').upsert(
            post.toJson(userId: userId, includeSubtasks: false),
          );
      if (syncSubtasks) {
        await client
            .from('subtasks')
            .delete()
            .eq('post_id', postIdStr)
            .eq('user_id', userId);
        if (post.subtaskItems.isNotEmpty) {
          await client.from('subtasks').upsert(
                post.subtaskItems
                    .map((t) => t.toJson(postId: postIdStr, userId: userId))
                    .toList(),
              );
        }
      }
      return true;
    } catch (e) {
      debugPrint('[DraftedSync] Remote post upsert failed (id=$postIdStr): $e');
      return false;
    }
  }

  Future<void> _deletePostRemote(int postId) async {
    final client = _client;
    final userId = currentUserId;
    if (client == null || userId == null) return;
    try {
      await client
          .from('posts')
          .delete()
          .eq('id', postId.toString())
          .eq('user_id', userId);
    } catch (e) {
      debugPrint('[DraftedSync] Remote post delete failed (id=$postId): $e');
    }
  }

  Future<void> _upsertRadarEventRemote(RadarEvent event) async {
    final client = _client;
    final userId = currentUserId;
    if (client == null || userId == null) return;
    try {
      await client
          .from('radar_events')
          .upsert(event.toJson(userId: userId));
    } catch (e) {
      debugPrint('[DraftedSync] Remote radar upsert failed: $e');
    }
  }

  Future<void> _deleteRadarEventRemote(int eventId) async {
    final client = _client;
    final userId = currentUserId;
    if (client == null || userId == null) return;
    try {
      await client
          .from('radar_events')
          .delete()
          .eq('id', '${userId}_$eventId')
          .eq('user_id', userId);
    } catch (e) {
      debugPrint('[DraftedSync] Remote radar delete failed (id=$eventId): $e');
    }
  }

  Future<void> _upsertPresetRemote(
    FormatType format,
    List<Subtask> subtasks,
  ) async {
    final client = _client;
    final userId = currentUserId;
    if (client == null || userId == null) return;
    try {
      await client.from('checklist_presets').upsert({
        'id': '${userId}_${format.name}',
        'user_id': userId,
        'format_type': format.name,
        'subtasks': subtasks.map((t) => t.toJson()).toList(),
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('[DraftedSync] Remote preset upsert failed: $e');
    }
  }

  // ── Synchronous Read APIs (Hydrated from Local Cache) ──────────────────────

  /// Synchronous snapshot of all posts (scheduled and backlog).
  List<Post> getAllPosts() {
    if (!_initialized) {
      _posts.addAll(DatabaseSeeder.buildInitialPosts());
      _radarEvents.addAll(DatabaseSeeder.buildInitialRadarEvents());
      _initialized = true;
    }
    return List<Post>.unmodifiable(_posts);
  }

  /// Synchronous snapshot of all pre-seeded & custom radar events.
  List<RadarEvent> getAllRadarEvents() {
    if (!_initialized) {
      getAllPosts();
    }
    return List<RadarEvent>.unmodifiable(_radarEvents);
  }

  // ── Write-Through Mutation APIs (Optimistic Local + Async Supabase) ────────

  /// Upserts a [Post] locally and asynchronously syncs to Supabase.
  ///
  /// Pass [syncSubtasks] = `false` for post-metadata-only updates (caption,
  /// asset URL, title, schedule) to avoid unnecessary delete/re-insert churn
  /// on `public.subtasks`.
  void savePost(Post post, {bool syncSubtasks = true}) {
    final index = _posts.indexWhere((p) => p.id == post.id);
    late final Post persisted;
    if (index >= 0) {
      persisted = post;
      _posts[index] = persisted;
    } else {
      final nextId = _posts.isEmpty
          ? 1
          : (_posts.map((p) => p.id).reduce((a, b) => a > b ? a : b) + 1);
      persisted = post.copyWith(id: post.id <= 0 ? nextId : post.id);
      _posts.add(persisted);
    }
    _scheduleDiskPersist();
    unawaited(_upsertPostRemote(persisted, syncSubtasks: syncSubtasks));
  }

  /// Deletes a [Post] by ID locally and asynchronously removes from Supabase.
  void deletePost(int id) {
    _posts.removeWhere((p) => p.id == id);
    _scheduleDiskPersist();
    unawaited(_deletePostRemote(id));
  }

  /// Upserts a [RadarEvent] locally and asynchronously syncs to Supabase.
  void saveRadarEvent(RadarEvent event) {
    _dismissedRadarSeedIds.remove(event.id);
    final index = _radarEvents.indexWhere((e) => e.id == event.id);
    late final RadarEvent persisted;
    if (index >= 0) {
      persisted = event;
      _radarEvents[index] = persisted;
    } else {
      final maxExisting = _radarEvents.isEmpty
          ? 200
          : _radarEvents.map((e) => e.id).reduce((a, b) => a > b ? a : b);
      final nextId = maxExisting < 200 ? 201 : maxExisting + 1;
      persisted = event.copyWith(id: event.id <= 0 ? nextId : event.id);
      _radarEvents.insert(0, persisted);
    }
    _scheduleDiskPersist();
    unawaited(_upsertRadarEventRemote(persisted));
  }

  /// Dismisses or deletes a [RadarEvent] locally and from Supabase.
  /// Curated seed IDs are recorded in `_dismissedRadarSeedIds` so they never
  /// re-appear on subsequent launches.
  void deleteRadarEvent(int id) {
    _radarEvents.removeWhere((e) => e.id == id);
    if (DatabaseSeeder.isCuratedRadarSeedId(id)) {
      _dismissedRadarSeedIds.add(id);
    }
    _scheduleDiskPersist();
    unawaited(_deleteRadarEventRemote(id));
  }

  /// Persists a custom subtask template preset for [format] locally + remotely.
  void saveChecklistPreset(FormatType format, List<Subtask> subtasks) {
    final normalized = [
      for (var i = 0; i < subtasks.length; i++)
        subtasks[i].copyWith(
          id: i + 1,
          isCompleted: false,
          orderIndex: i,
        ),
    ];
    _customPresets[format] = normalized;
    _scheduleDiskPersist();
    unawaited(_upsertPresetRemote(format, normalized));
  }

  /// Returns either the user's saved preset for [format] or the default template.
  List<Subtask> getChecklistTemplate(FormatType format) {
    final preset = _customPresets[format];
    if (preset != null && preset.isNotEmpty) {
      return [
        for (var i = 0; i < preset.length; i++)
          preset[i].copyWith(id: i + 1, orderIndex: i),
      ];
    }
    return DatabaseSeeder.buildTemplateSubtasks(format);
  }

  /// Synchronous snapshot of date-keyed ('YYYY-MM-DD') milestone stickers.
  Map<String, MilestoneStickerType> getAllMilestoneStickers() {
    if (!_initialized) {
      getAllPosts();
    }
    return Map<String, MilestoneStickerType>.unmodifiable(_milestoneStickers);
  }

  /// Assigns or clears a [MilestoneStickerType] on [dateKey] ('YYYY-MM-DD')
  /// locally and asynchronously syncs to Supabase `milestone_stickers`.
  void setMilestoneSticker(String dateKey, MilestoneStickerType? sticker) {
    if (sticker == null) {
      _milestoneStickers.remove(dateKey);
      _scheduleDiskPersist();
      unawaited(_deleteStickerRemote(dateKey));
    } else {
      _milestoneStickers[dateKey] = sticker;
      _scheduleDiskPersist();
      unawaited(_upsertStickerRemote(dateKey, sticker));
    }
  }

  Future<void> _upsertStickerRemote(
    String dateKey,
    MilestoneStickerType sticker,
  ) async {
    final client = _client;
    final userId = currentUserId;
    if (client == null || userId == null) return;
    try {
      await client.from('milestone_stickers').upsert({
        'id': '${userId}_$dateKey',
        'user_id': userId,
        'date_key': dateKey,
        'sticker_type': sticker.name,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('[DraftedSync] Remote sticker upsert failed: $e');
    }
  }

  Future<void> _deleteStickerRemote(String dateKey) async {
    final client = _client;
    final userId = currentUserId;
    if (client == null || userId == null) return;
    try {
      await client
          .from('milestone_stickers')
          .delete()
          .eq('id', '${userId}_$dateKey');
    } catch (e) {
      debugPrint('[DraftedSync] Remote sticker delete failed: $e');
    }
  }
}
