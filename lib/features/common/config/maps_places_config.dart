import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Reads Android-only Maps/Places API configuration through `true_bus/maps_config`
/// without hardcoding API keys in Dart source files.
class MapsPlacesConfig {
  MapsPlacesConfig._();

  static const MethodChannel channel = MethodChannel('true_bus/maps_config');
  static const String getPlacesApiKeyMethod = 'getPlacesApiKey';

  static String? _cachedAndroidPlacesApiKey;
  static bool _hasAttemptedLoad = false;

  /// Returns the configured Google Places API key on Android, or `null` when
  /// running on non-Android platforms or when no key is available.
  static Future<String?> getAndroidPlacesApiKey() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }
    if (_hasAttemptedLoad && _cachedAndroidPlacesApiKey != null) {
      return _cachedAndroidPlacesApiKey;
    }
    try {
      final String? rawKey =
          await channel.invokeMethod<String>(getPlacesApiKeyMethod);
      final String trimmed = (rawKey ?? '').trim();
      final bool hasKey = trimmed.isNotEmpty;
      _hasAttemptedLoad = true;
      _cachedAndroidPlacesApiKey = hasKey ? trimmed : null;
      if (kDebugMode) {
        debugPrint(
          '[PLACES CONFIG] MethodChannel succeeded=true, keyFound=$hasKey',
        );
      }
    } on MissingPluginException catch (e) {
      _cachedAndroidPlacesApiKey = null;
      if (kDebugMode) {
        debugPrint(
          '[PLACES CONFIG] MethodChannel MissingPluginException (${e.message ?? 'unregistered'})',
        );
      }
    } on PlatformException catch (e) {
      _cachedAndroidPlacesApiKey = null;
      if (kDebugMode) {
        debugPrint(
          '[PLACES CONFIG] MethodChannel PlatformException (code=${e.code})',
        );
      }
    } catch (_) {
      _cachedAndroidPlacesApiKey = null;
      if (kDebugMode) {
        debugPrint('[PLACES CONFIG] MethodChannel failed with unexpected error');
      }
    }
    return _cachedAndroidPlacesApiKey;
  }

  /// Clears cached configuration (intended for automated tests).
  @visibleForTesting
  static void clearCacheForTesting() {
    _cachedAndroidPlacesApiKey = null;
    _hasAttemptedLoad = false;
  }
}

