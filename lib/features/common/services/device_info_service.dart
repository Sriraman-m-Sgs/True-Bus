import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Resolves a consistent device identifier using [DeviceInfoPlugin].
class DeviceInfoService {
  DeviceInfoService._();

  static const String fallbackDeviceId = 'unknown_device';

  static final DeviceInfoPlugin _plugin = DeviceInfoPlugin();
  static String? _cachedDeviceId;

  @visibleForTesting
  static void setTestDeviceId(String? deviceId) {
    _cachedDeviceId = deviceId;
  }

  static Future<String> getDeviceId() async {
    if (_cachedDeviceId != null && _cachedDeviceId!.isNotEmpty) {
      return _cachedDeviceId!;
    }

    String resolved = fallbackDeviceId;
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final androidInfo = await _plugin.androidInfo;
        final candidate = androidInfo.id.trim();
        if (candidate.isNotEmpty) {
          resolved = candidate;
        } else if (androidInfo.model.trim().isNotEmpty) {
          resolved = androidInfo.model.trim();
        }
      } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        final iosInfo = await _plugin.iosInfo;
        final candidate = iosInfo.identifierForVendor?.trim() ?? '';
        if (candidate.isNotEmpty) {
          resolved = candidate;
        } else if (iosInfo.model.trim().isNotEmpty) {
          resolved = iosInfo.model.trim();
        }
      } else if (kIsWeb) {
        final webInfo = await _plugin.webBrowserInfo;
        final candidate = webInfo.userAgent?.trim() ?? '';
        if (candidate.isNotEmpty) {
          resolved = 'web_${candidate.hashCode}';
        }
      }
    } on MissingPluginException {
      resolved = fallbackDeviceId;
    } on PlatformException {
      resolved = fallbackDeviceId;
    } catch (_) {
      resolved = fallbackDeviceId;
    }

    _cachedDeviceId = resolved;
    return resolved;
  }
}

