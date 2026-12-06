import 'package:shared_preferences/shared_preferences.dart';

class PlantScraperSettings {
  PlantScraperSettings._();

  static const preferenceKey = 'plant_scraper_base_url';
  static const defaultBaseUrl = String.fromEnvironment(
    'PLANT_SCRAPER_BASE_URL',
    defaultValue: 'http://192.168.1.172:8765',
  );

  static Future<String> loadBaseUrl() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(preferenceKey) ?? defaultBaseUrl;
  }

  static Future<Uri> loadBaseUri() async {
    return parseBaseUrl(await loadBaseUrl());
  }

  static Future<void> saveBaseUrl(String value) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(preferenceKey, parseBaseUrl(value).toString());
  }

  static Uri parseBaseUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const FormatException(
        'Saisissez une URL de base HTTP(S), par exemple '
        'http://192.168.1.20:8765.',
      );
    }

    return uri;
  }
}
