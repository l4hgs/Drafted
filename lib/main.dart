import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'data/local/local_database.dart';
import 'data/services/notification_service.dart';
import 'features/auth/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize offline-first write-through repository (local JSON + Supabase sync).
  await DraftedRepository.instance.initialize();
  // Initialize on-device local notification channels (safe no-op if unsupported).
  await NotificationService.instance.initialize();

  runApp(
    const ProviderScope(
      child: DraftedApp(),
    ),
  );
}

/// Root application widget for **Drafted** ("Pastel Tactile Editorial").
class DraftedApp extends StatelessWidget {
  const DraftedApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Drafted',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const DraftedAuthGate(),
      onUnknownRoute: (_) => MaterialPageRoute<void>(
        builder: (_) => const DraftedAuthGate(),
      ),
    );
  }
}
