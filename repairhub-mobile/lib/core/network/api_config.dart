import 'dart:convert';
import 'dart:typed_data';

abstract final class ApiConfig {
  /// Default Base URL API.
  /// Can be overridden via `--dart-define=API_BASE_URL=https://...` at build time
  /// or changed dynamically from the in-app "Atur Server API" sheet.
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://repairhub-production-b4be83d5.up.railway.app/api',
  );

  static const String prefsBaseUrlKey = 'repairhub_api_base_url';
  static const String prefsAuthTokenKey = 'repairhub_auth_token';
  static const String prefsCachedUserKey = 'repairhub_cached_user';

  /// Normalizes user-entered server URLs so both `https://app.koyeb.app`
  /// and `https://app.koyeb.app/api/` resolve cleanly to `https://app.koyeb.app/api`.
  static String normalizeBaseUrl(String raw) {
    String url = raw.trim();
    if (url.isEmpty) return defaultBaseUrl;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    final uri = Uri.tryParse(url);
    if (uri != null && (uri.path.isEmpty || uri.path == '/')) {
      url = '$url/api';
    }
    return url;
  }

  /// Rewrites `localhost` / `127.0.0.1` storage URLs returned by Laravel
  /// to match the active server origin reachable from the Android device.
  static String? resolveMediaUrl(String? rawUrl, String? baseUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final trimmed = rawUrl.trim();
    if (baseUrl == null || baseUrl.isEmpty) return trimmed;

    final baseUri = Uri.tryParse(normalizeBaseUrl(baseUrl));
    if (baseUri == null) return trimmed;

    final origin =
        '${baseUri.scheme}://${baseUri.host}${baseUri.hasPort ? ':${baseUri.port}' : ''}';

    if (trimmed.startsWith('/')) {
      return '$origin$trimmed';
    }

    final mediaUri = Uri.tryParse(trimmed);
    if (mediaUri != null &&
        (mediaUri.host == 'localhost' || mediaUri.host == '127.0.0.1')) {
      final pathAndQuery =
          '${mediaUri.path}${mediaUri.hasQuery ? '?${mediaUri.query}' : ''}';
      return '$origin$pathAndQuery';
    }

    return trimmed;
  }

  static double parseDouble(Object? value, [double fallback = 0.0]) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? fallback;
  }

  static double? parseNullableDouble(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static int parseInt(Object? value, [int fallback = 0]) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? fallback;
  }

  static bool parseBool(Object? value, [bool fallback = false]) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is num) return value != 0;
    final s = value.toString().toLowerCase();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
    return fallback;
  }

  /// Minimal valid 1x1 PNG image bytes used when a quick sample preset is chosen
  /// without opening camera/gallery, ensuring multipart image validation succeeds.
  static final Uint8List samplePlaceholderPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );
}
