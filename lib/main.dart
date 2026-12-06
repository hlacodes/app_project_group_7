import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'services/ai_assistant_service.dart';
import 'services/app_config_service.dart';
import 'services/auth_service.dart';
import 'services/deep_link_service.dart';
import 'services/google_maps_service.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'services/qr_scanner_service.dart';
import 'services/settings_service.dart';
import 'services/supabase_service.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Follow phone rotation: allow both portrait and landscape orientations.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  final prefs = await SharedPreferences.getInstance();
  final db = SupabaseService(prefs);
  await db.init();
  final auth = AuthService(db, prefs);
  await auth.restoreSession();
  final notifications = NotificationService();
  await notifications.init();
  final links = DeepLinkService();
  await links.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SupabaseService>.value(value: db),
        ChangeNotifierProvider<AuthService>.value(value: auth),
        ChangeNotifierProvider<ThemeController>(create: (_) => ThemeController(prefs)),
        ChangeNotifierProvider<SettingsService>(create: (_) => SettingsService(prefs)),
        ChangeNotifierProvider<AppConfigService>(create: (_) => AppConfigService(prefs)),
        ChangeNotifierProvider<DeepLinkService>.value(value: links),
        Provider<NotificationService>.value(value: notifications),
        Provider<LocationService>(create: (_) => LocationService()),
        Provider<GoogleMapsService>(create: (_) => GoogleMapsService()),
        Provider<QrScannerService>(create: (_) => QrScannerService()),
        Provider<AiAssistantService>(create: (_) => AiAssistantService()),
      ],
      child: const SafeParkApp(),
    ),
  );
}
