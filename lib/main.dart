import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kuet_cse_automation/app.dart';

import 'config/push_config.dart';
import 'config/backend_config.dart';
import 'services/background_notification_service.dart';
import 'services/local_notification_service.dart';
import 'services/push_notification_service.dart';
import 'services/session_service.dart';
import 'services/supabase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Prevent Google Fonts from attempting HTTP downloads at runtime —
  // fonts are bundled via pubspec, so this avoids first-frame jank.
  GoogleFonts.config.allowRuntimeFetching = false;

  final backend = BackendConfig.current;
  // The same client uses managed Supabase or the self-hosted REST gateway.
  await SupabaseService.initialize(
    supabaseUrl: backend.dataUrl,
    supabaseAnonKey: backend.anonKey,
  );
  await SessionService.bindToSelectedBackend();

  // Setup foreground notifications and request runtime notification permission.
  await LocalNotificationService.initialize();
  await LocalNotificationService.requestPermission();
  await PushConfig.initialize();
  await PushNotificationService.initialize();

  // Configure background notification polling service (started on login)
  await BackgroundNotificationService.initialize();

  runApp(CSEApp());
}
