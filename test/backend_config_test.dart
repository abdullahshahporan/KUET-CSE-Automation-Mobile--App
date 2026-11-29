import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kuet_cse_automation/config/backend_config.dart';
import 'package:kuet_cse_automation/services/session_service.dart';
import 'package:kuet_cse_automation/services/session_token_store.dart';
import 'package:kuet_cse_automation/services/supabase_core.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('managed build uses its Supabase project and portal API', () {
    final settings = BackendSettings.resolve(
      mode: 'supabase',
      postgresUrl: '',
      postgresAnonKey: '',
      managedUrl: 'https://project.supabase.co/',
      managedAnonKey: 'public-key',
      managedBackendUrl: 'https://portal.example.org/',
    );
    expect(settings.dataUrl, 'https://project.supabase.co');
    expect(settings.apiUrl, 'https://portal.example.org');
    expect(settings.anonKey, 'public-key');
    expect(settings.hasRealtime, isTrue);
  });

  test('PostgreSQL build routes both data and API to its own portal', () {
    final settings = BackendSettings.resolve(
      mode: 'postgres',
      postgresUrl: 'https://local.example.org/',
      postgresAnonKey: 'local-public-key',
      managedUrl: 'https://project.supabase.co',
      managedAnonKey: 'managed-key',
      managedBackendUrl: 'https://managed.example.org',
    );
    expect(settings.dataUrl, 'https://local.example.org');
    expect(settings.apiUrl, 'https://local.example.org');
    expect(settings.anonKey, 'local-public-key');
    expect(settings.hasRealtime, isFalse);
  });

  test('PostgreSQL build requires the public key and a server origin', () {
    BackendSettings resolve(String url, String key) => BackendSettings.resolve(
      mode: 'postgres',
      postgresUrl: url,
      postgresAnonKey: key,
      managedUrl: 'https://project.supabase.co',
      managedAnonKey: 'managed-key',
      managedBackendUrl: 'https://managed.example.org',
    );
    expect(() => resolve('', 'key'), throwsStateError);
    expect(
      () => resolve('https://local.example.org/rest/v1', 'key'),
      throwsStateError,
    );
    expect(() => resolve('https://local.example.org', ''), throwsStateError);
    expect(
      () => BackendSettings.resolve(
        mode: 'other',
        postgresUrl: '',
        postgresAnonKey: '',
        managedUrl: '',
        managedAnonKey: '',
        managedBackendUrl: '',
      ),
      throwsStateError,
    );
  });

  test('switching installation clears old session and cached data', () async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({
      'session_backend_identity':
          'postgres|https://old.example.org|https://old.example.org',
      'is_logged_in': true,
      'user_id': 'old-user',
      'local_notification_history_old-user': 'old-cache',
    });
    await SessionTokenStore.write('old-token');
    await SessionService.bindToSelectedBackend();
    final prefs = await SupabaseCore.ensurePrefs();
    expect(
      prefs.getString('session_backend_identity'),
      BackendConfig.current.identity,
    );
    expect(prefs.getBool('is_logged_in'), isNull);
    expect(prefs.getString('local_notification_history_old-user'), isNull);
    expect(await SessionTokenStore.read(), isNull);
  });
}
