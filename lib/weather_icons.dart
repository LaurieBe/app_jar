import 'package:flutter/widgets.dart';
import 'package:material_symbols_icons/symbols.dart';

IconData weatherIconForConditions({
  required double minimumTemperatureCelsius,
  required int weatherCode,
}) {
  if (minimumTemperatureCelsius < 0) return Symbols.ac_unit;
  if (minimumTemperatureCelsius <= 5) return Symbols.thermometer_alert;

  if (weatherCode == 0) return Symbols.clear_day;
  if (weatherCode == 1 || weatherCode == 2) {
    return Symbols.partly_cloudy_day;
  }
  if (weatherCode == 3) return Symbols.cloud;
  if (weatherCode == 45 || weatherCode == 48) return Symbols.mist;
  if (weatherCode >= 51 && weatherCode <= 67) return Symbols.rainy;
  if (weatherCode >= 71 && weatherCode <= 86) return Symbols.weather_snowy;
  if (weatherCode == 95 || weatherCode == 96) return Symbols.thunderstorm;
  if (weatherCode >= 97 && weatherCode <= 99) return Symbols.storm;
  return Symbols.cloud;
}
