import 'package:shared_preferences/shared_preferences.dart';

class WeatherSettings {
  WeatherSettings._();

  static const postalCodePreferenceKey = 'weather_postal_code';

  static Future<String?> loadPostalCode() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(postalCodePreferenceKey);
  }

  static Future<void> savePostalCode(String value) async {
    final postalCode = validatePostalCode(value);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(postalCodePreferenceKey, postalCode);
  }

  static String validatePostalCode(String value) {
    final postalCode = value.trim();
    if (!RegExp(r'^\d{5}$').hasMatch(postalCode)) {
      throw const FormatException(
        'Saisissez un code postal français à 5 chiffres.',
      );
    }
    return postalCode;
  }
}
