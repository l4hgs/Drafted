import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../data/local/local_database.dart';
import '../../presentation/controllers/calendar_controller.dart';

/// Opens the minimalist Creator Account & Sync bottom sheet from the top header avatar.
Future<void> showAccountSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _AccountSheet(parentRef: ref),
  );
}

class _AccountSheet extends StatefulWidget {
  final WidgetRef parentRef;

  const _AccountSheet({required this.parentRef});

  @override
  State<_AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends State<_AccountSheet> {
  bool _syncing = false;
  bool _signingOut = false;

  User? get _currentUser {
    if (!DraftedRepository.instance.isSupabaseEnabled) return null;
    try {
      return Supabase.instance.client.auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  Future<void> _syncNow() async {
    setState(() => _syncing = true);
    await DraftedRepository.instance.syncWithSupabase();
    widget.parentRef.invalidate(postsControllerProvider);
    widget.parentRef.invalidate(radarControllerProvider);
    widget.parentRef.invalidate(milestoneStickersControllerProvider);
    if (mounted) {
      setState(() => _syncing = false);
      Navigator.of(context).pop();
    }
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await DraftedRepository.instance.clearLocalCacheAndReset();
      if (DraftedRepository.instance.isSupabaseEnabled) {
        await Supabase.instance.client.auth.signOut();
      }
      widget.parentRef.invalidate(postsControllerProvider);
      widget.parentRef.invalidate(radarControllerProvider);
      widget.parentRef.invalidate(milestoneStickersControllerProvider);
    } finally {
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _currentUser;
    final email = user?.email ?? 'Offline Local Workspace';

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Account & Sync',
                  style: AppTypography.sans(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoalInk,
                    letterSpacing: -0.4,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: user != null
                        ? AppColors.statusGreenTint
                        : AppColors.softWell,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: user != null
                              ? AppColors.statusGreen
                              : AppColors.textMuted,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        user != null ? 'SYNCED WITH DRAFTY' : 'LOCAL MODE',
                        style: AppTypography.pixel(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: user != null
                              ? AppColors.statusGreenText
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.softWell,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SIGNED IN AS',
                    style: AppTypography.pixel(
                      fontSize: 11,
                      color: AppColors.textMuted,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    email,
                    style: AppTypography.sans(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.charcoalInk,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (DraftedRepository.instance.isSupabaseEnabled) ...[
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _syncing || _signingOut ? null : _syncNow,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.charcoalInk,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: Text(
                    _syncing ? 'Syncing with Drafty…' : 'Sync Drafty Ideas Now',
                    style: AppTypography.sans(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (user != null)
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: _signingOut ? null : _signOut,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.outlineVariant),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: Text(
                    _signingOut ? 'Signing out…' : 'Sign Out & Clear Local Cache',
                    style: AppTypography.sans(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
