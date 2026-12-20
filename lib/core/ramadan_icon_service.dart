import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// Switches Android launcher icon via activity-alias when Ramadan mode toggles.
/// Safe no-op on web/iOS/unsupported platforms.
class RamadanIconService {
  static const MethodChannel _ch = MethodChannel('com.khayrummah.app/launcher_icon');

  static Future<void> applyRamadanIcon(bool enabled) async {
    if (kIsWeb) return;
    try {
      await _ch.invokeMethod('setRamadanIcon', {'enabled': enabled});
    } catch (_) {
      // Silently ignore on platforms or debug builds without alias registered.
    }
  }
}
