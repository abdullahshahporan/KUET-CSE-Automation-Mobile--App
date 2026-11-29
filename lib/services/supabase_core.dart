import 'authenticated_data_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/backend_config.dart';

/// Core Supabase client accessor and initialization.
///
/// This is the single place that holds the Supabase client and
/// SharedPreferences instances. Other services depend on this.
class SupabaseCore {
  SupabaseCore._();

  static SupabaseClient? _client;
  static SharedPreferences? _prefs;

  /// Initialize Supabase + SharedPreferences. Call once in `main()`.
  static Future<void> initialize({
    String? supabaseUrl,
    String? supabaseAnonKey,
  }) async {
    await Supabase.initialize(
      url: supabaseUrl ?? BackendConfig.current.dataUrl,
      anonKey: supabaseAnonKey ?? BackendConfig.current.anonKey,
      debug: kDebugMode,
      httpClient: AuthenticatedDataClient(),
    );
    _client = Supabase.instance.client;
    _prefs = await SharedPreferences.getInstance();
    await _prefs!.remove('user_token');
    await const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    ).delete(key: 'biometric_login_password');
  }

  /// Ensure SharedPreferences is ready (safety net).
  static Future<SharedPreferences> ensurePrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  /// Get the Supabase client singleton.
  static SupabaseClient get client {
    if (_client == null) {
      try {
        _client = Supabase.instance.client;
      } catch (e) {
        throw Exception(
          'Supabase not initialized. Call SupabaseCore.initialize() first.',
        );
      }
    }
    return _client!;
  }

  /// Shorthand for `client.from(table)`.
  static SupabaseQueryBuilder from(String table) => client.from(table);

  /// Access to SharedPreferences (can be null if not yet initialized).
  static SharedPreferences? get prefs => _prefs;
}
