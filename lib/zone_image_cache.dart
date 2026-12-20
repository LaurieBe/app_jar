import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

/// Cache en mémoire des images de zones.
///
/// Les fichiers restent la source persistante ; ce cache évite de relire
/// SharedPreferences à chaque création d'écran.
class ZoneImageCache {
  const ZoneImageCache._();

  static final Map<int, String> _paths = <int, String>{};

  static String? cachedPath(int zoneId) => _paths[zoneId];

  static Future<String?> load(int zoneId) {
    final cachedPath = _paths[zoneId];
    if (cachedPath != null) {
      return Future<String?>.value(cachedPath);
    }
    return _load(zoneId);
  }

  static Future<String?> _load(int zoneId) async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('zone_image_$zoneId');
    if (path == null || path.isEmpty || !File(path).existsSync()) {
      return null;
    }
    _paths[zoneId] = path;
    return path;
  }

  static void setPath(int zoneId, String path) {
    _paths[zoneId] = path;
  }

  static void remove(int zoneId) {
    _paths.remove(zoneId);
  }
}
