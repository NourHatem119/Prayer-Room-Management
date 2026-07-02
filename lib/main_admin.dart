import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'src/admin/admin_controller.dart';
import 'src/admin/admin_shell.dart';
import 'src/data/aladhan_api.dart';
import 'src/data/backend_setup.dart';
import 'src/data/mock_prayer_repository.dart';
import 'src/data/prayer_repository.dart';
import 'src/data/settings_repository.dart';
import 'src/theme/app_theme.dart';

/// Entry point for the Admin Web Dashboard (bulk operations & setup).
///
/// Run with: `flutter run -t lib/main_admin.dart -d chrome`
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Shared Firestore backend when configured (so admin edits reach the display
  // in real time); mock fallback for local dev without Firebase config.
  final backend = await tryFirebaseBackend(cacheDisplay: false);
  final PrayerRepository prayers = backend?.prayers ?? MockPrayerRepository();
  final SettingsRepository settings =
      backend?.settings ?? MockSettingsRepository();
  // The "Fetch from Aladhan" action is offered only against the shared backend.
  final AladhanApi? api = backend != null ? AladhanApi() : null;

  runApp(AdminApp(prayers: prayers, settings: settings, api: api));
}

class AdminApp extends StatelessWidget {
  const AdminApp({
    super.key,
    required this.prayers,
    required this.settings,
    this.api,
  });

  final PrayerRepository prayers;
  final SettingsRepository settings;
  final AladhanApi? api;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) =>
          AdminController(prayers: prayers, settings: settings, api: api),
      child: MaterialApp(
        title: 'Prayer Times Admin',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.admin(),
        home: const AdminShell(),
      ),
    );
  }
}
