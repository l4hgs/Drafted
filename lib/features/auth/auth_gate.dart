import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/local/local_database.dart';
import '../../presentation/controllers/calendar_controller.dart';
import '../../presentation/screens/calendar_screen.dart';
import 'auth_screen.dart';

/// Root session gate listening to `Supabase.instance.client.auth.onAuthStateChange`.
///
/// - When Supabase is configured and enabled: routes unauthenticated users to
///   [AuthScreen] and authenticated users into [CalendarScreen], triggering a
///   user-scoped Supabase sync whenever the active user changes.
/// - When running offline-only / in unit tests (`isSupabaseEnabled == false`):
///   routes directly to [CalendarScreen].
class DraftedAuthGate extends ConsumerStatefulWidget {
  const DraftedAuthGate({super.key});

  @override
  ConsumerState<DraftedAuthGate> createState() => _DraftedAuthGateState();
}

class _DraftedAuthGateState extends ConsumerState<DraftedAuthGate>
    with WidgetsBindingObserver {
  StreamSubscription<AuthState>? _authSub;
  Session? _session;
  String? _lastSyncedUserId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (DraftedRepository.instance.isSupabaseEnabled) {
      final auth = Supabase.instance.client.auth;
      _session = auth.currentSession;
      if (_session != null) {
        _syncForSession(_session!);
      }
      _authSub = auth.onAuthStateChange.listen((data) {
        final nextSession = data.session;
        if (!mounted) return;
        setState(() => _session = nextSession);
        if (nextSession != null) {
          _syncForSession(nextSession);
        } else {
          _lastSyncedUserId = null;
          unawaited(DraftedRepository.instance.stopRealtimeSync());
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Auto-pull newly scheduled posts from Drafty whenever the user switches back to Drafted.
    if (state == AppLifecycleState.resumed && _session != null) {
      _syncForSession(_session!);
    }
  }

  Future<void> _syncForSession(Session session) async {
    final uid = session.user.id;
    final switchedUser = _lastSyncedUserId != null && _lastSyncedUserId != uid;
    _lastSyncedUserId = uid;
    await DraftedRepository.instance.syncForCurrentUser(
      clearLocalFirst: switchedUser,
    );
    if (!mounted) return;
    ref.invalidate(postsControllerProvider);
    ref.invalidate(radarControllerProvider);
    ref.invalidate(milestoneStickersControllerProvider);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!DraftedRepository.instance.isSupabaseEnabled) {
      return const CalendarScreen();
    }
    if (_session == null) {
      return const AuthScreen();
    }
    return const CalendarScreen();
  }
}
