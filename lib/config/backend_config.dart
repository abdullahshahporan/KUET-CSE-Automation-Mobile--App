import 'supabase_config.dart';

/// One build selects the data service and its matching web API.
class BackendConfig {
  BackendConfig._();

  static const mode = String.fromEnvironment(
    'DATA_BACKEND',
    defaultValue: 'supabase',
  );
  static const postgresUrl = String.fromEnvironment('POSTGRES_BACKEND_URL');
  static const postgresAnonKey = String.fromEnvironment('POSTGRES_ANON_KEY');
  static const managedUrl = String.fromEnvironment('SUPABASE_URL');
  static const managedAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const managedBackendUrl = String.fromEnvironment('BACKEND_URL');

  static final current = BackendSettings.resolve(
    mode: mode,
    postgresUrl: postgresUrl,
    postgresAnonKey: postgresAnonKey,
    managedUrl: managedUrl.isEmpty ? SupabaseConfig.supabaseUrl : managedUrl,
    managedAnonKey: managedAnonKey.isEmpty
        ? SupabaseConfig.supabaseAnonKey
        : managedAnonKey,
    managedBackendUrl: managedBackendUrl.isEmpty
        ? SupabaseConfig.backendUrl
        : managedBackendUrl,
  );
}

class BackendSettings {
  final String mode;
  final String dataUrl;
  final String anonKey;
  final String apiUrl;

  const BackendSettings._(this.mode, this.dataUrl, this.anonKey, this.apiUrl);

  bool get hasRealtime => mode == 'supabase';

  String get identity => '$mode|$dataUrl|$apiUrl';

  static BackendSettings resolve({
    required String mode,
    required String postgresUrl,
    required String postgresAnonKey,
    required String managedUrl,
    required String managedAnonKey,
    required String managedBackendUrl,
  }) {
    if (mode == 'postgres') {
      final origin = _origin(postgresUrl, 'POSTGRES_BACKEND_URL');
      if (postgresAnonKey.trim().isEmpty) {
        throw StateError('POSTGRES_ANON_KEY is required for PostgreSQL builds');
      }
      return BackendSettings._('postgres', origin, postgresAnonKey, origin);
    }
    if (mode == 'supabase') {
      return BackendSettings._(
        'supabase',
        _origin(managedUrl, 'SUPABASE_URL'),
        managedAnonKey,
        _origin(managedBackendUrl, 'BACKEND_URL'),
      );
    }
    throw StateError('DATA_BACKEND must be supabase or postgres');
  }

  static String _origin(String value, String name) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw StateError('$name must be an HTTP(S) server origin');
    }
    return uri.origin;
  }
}
