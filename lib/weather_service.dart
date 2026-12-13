import 'dart:convert';

import 'package:app_jar/plant.dart';
import 'package:app_jar/weather_settings.dart';
import 'package:http/http.dart' as http;

enum PlantWeatherRiskLevel { moderate, high, extreme }

class PlantWeatherRisk {
  const PlantWeatherRisk({
    required this.plantName,
    required this.hardinessTemperatureCelsius,
    required this.level,
    this.imageUrl,
    this.sourceUrl,
  });

  final String plantName;
  final double hardinessTemperatureCelsius;
  final PlantWeatherRiskLevel level;
  final String? imageUrl;
  final String? sourceUrl;
}

class WeatherRiskDay {
  const WeatherRiskDay({
    required this.date,
    required this.minimumTemperatureCelsius,
    required this.maximumTemperatureCelsius,
    required this.weatherCode,
    required this.plantRisks,
  });

  final DateTime date;
  final double minimumTemperatureCelsius;
  final double maximumTemperatureCelsius;
  final int weatherCode;
  final List<PlantWeatherRisk> plantRisks;
}

class WeatherForecast {
  const WeatherForecast({
    required this.locationName,
    required this.postalCode,
    this.latitude,
    this.longitude,
    required this.days,
    required this.plantsWithoutHardinessCount,
  });

  final String locationName;
  final String postalCode;
  final double? latitude;
  final double? longitude;
  final List<WeatherRiskDay> days;
  final int plantsWithoutHardinessCount;
}

class WeatherService {
  const WeatherService({http.Client? client}) : _client = client;

  static const moderateRiskMarginCelsius = 2.0;
  static const extremeRiskMarginCelsius = 5.0;
  static const _requestTimeout = Duration(seconds: 15);

  final http.Client? _client;

  Future<WeatherForecast> loadForecast(
    String postalCode,
    List<Plant> plants,
  ) async {
    final normalizedPostalCode = WeatherSettings.validatePostalCode(postalCode);
    final location = await _findLocation(normalizedPostalCode);
    final weather = await _loadDailyTemperatures(
      location.latitude,
      location.longitude,
    );

    final plantsWithoutHardinessCount = plants
        .where((plant) => plant.hardinessTemperatureCelsius == null)
        .length;
    final monitoredPlants = plants
        .where((plant) => plant.hardinessTemperatureCelsius != null)
        .toList();
    final days = <WeatherRiskDay>[];

    for (var index = 0; index < weather.dates.length; index++) {
      final minimumTemperature = weather.minimumTemperatures[index];
      final plantRisks = <PlantWeatherRisk>[];

      for (final plant in monitoredPlants) {
        final threshold = plant.hardinessTemperatureCelsius!;
        if (minimumTemperature <=
            threshold - extremeRiskMarginCelsius) {
          plantRisks.add(
            PlantWeatherRisk(
              plantName: plant.name,
              hardinessTemperatureCelsius: threshold,
              level: PlantWeatherRiskLevel.extreme,
              imageUrl: plant.imageUrl,
              sourceUrl: plant.sourceUrl,
            ),
          );
        } else if (minimumTemperature <= threshold) {
          plantRisks.add(
            PlantWeatherRisk(
              plantName: plant.name,
              hardinessTemperatureCelsius: threshold,
              level: PlantWeatherRiskLevel.high,
              imageUrl: plant.imageUrl,
              sourceUrl: plant.sourceUrl,
            ),
          );
        } else if (minimumTemperature <=
            threshold + moderateRiskMarginCelsius) {
          plantRisks.add(
            PlantWeatherRisk(
              plantName: plant.name,
              hardinessTemperatureCelsius: threshold,
              level: PlantWeatherRiskLevel.moderate,
              imageUrl: plant.imageUrl,
              sourceUrl: plant.sourceUrl,
            ),
          );
        }
      }

      days.add(
        WeatherRiskDay(
          date: weather.dates[index],
          minimumTemperatureCelsius: minimumTemperature,
          maximumTemperatureCelsius: weather.maximumTemperatures[index],
          weatherCode: weather.weatherCodes[index],
          plantRisks: List.unmodifiable(plantRisks),
        ),
      );
    }

    return WeatherForecast(
      locationName: location.name,
      postalCode: normalizedPostalCode,
      latitude: location.latitude,
      longitude: location.longitude,
      days: List.unmodifiable(days),
      plantsWithoutHardinessCount: plantsWithoutHardinessCount,
    );
  }

  Future<_WeatherLocation> _findLocation(String postalCode) async {
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': postalCode,
      'count': '20',
      'language': 'fr',
      'format': 'json',
      'countryCode': 'FR',
    });
    final response = await _get(uri);
    if (response.statusCode != 200) {
      throw FormatException(
        'Le service de localisation météo a répondu '
        '(${response.statusCode}).',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Réponse de localisation météo invalide.');
    }
    final results = decoded['results'];
    if (results is! List) {
      throw FormatException(
        'Aucune localité trouvée pour le code postal $postalCode.',
      );
    }

    for (final result in results) {
      if (result is! Map<String, dynamic>) continue;
      final postcodes = result['postcodes'];
      if (postcodes is! List || !postcodes.contains(postalCode)) continue;

      final latitude = _asDouble(result['latitude']);
      final longitude = _asDouble(result['longitude']);
      final name = result['name'];
      if (latitude == null || longitude == null || name is! String) {
        continue;
      }
      return _WeatherLocation(name, latitude, longitude);
    }

    throw FormatException(
      'Aucune localité française trouvée pour le code postal $postalCode.',
    );
  }

  Future<_DailyWeather> _loadDailyTemperatures(
    double latitude,
    double longitude,
  ) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'daily': 'temperature_2m_min,temperature_2m_max,weather_code',
      'forecast_days': '7',
      'timezone': 'auto',
    });
    final response = await _get(uri);
    if (response.statusCode != 200) {
      throw FormatException(
        'Le service météo a répondu (${response.statusCode}).',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['daily'] is! Map) {
      throw const FormatException('Réponse météo invalide.');
    }
    final daily = decoded['daily'] as Map;
    final rawDates = daily['time'];
    final rawMinimumTemperatures = daily['temperature_2m_min'];
    final rawMaximumTemperatures = daily['temperature_2m_max'];
    final rawWeatherCodes = daily['weather_code'];
    if (rawDates is! List ||
        rawMinimumTemperatures is! List ||
        rawMaximumTemperatures is! List ||
        rawWeatherCodes is! List ||
        rawDates.length != rawMinimumTemperatures.length ||
        rawDates.length != rawMaximumTemperatures.length ||
        rawDates.length != rawWeatherCodes.length ||
        rawDates.isEmpty) {
      throw const FormatException('Prévisions de températures invalides.');
    }

    final dates = <DateTime>[];
    final minimumTemperatures = <double>[];
    final maximumTemperatures = <double>[];
    final weatherCodes = <int>[];
    for (var index = 0; index < rawDates.length; index++) {
      final date = rawDates[index];
      final minimumTemperature = _asDouble(rawMinimumTemperatures[index]);
      final maximumTemperature = _asDouble(rawMaximumTemperatures[index]);
      final weatherCode = _asInt(rawWeatherCodes[index]);
      if (date is! String ||
          minimumTemperature == null ||
          maximumTemperature == null ||
          weatherCode == null) {
        throw const FormatException('Prévisions de températures invalides.');
      }
      dates.add(DateTime.parse(date));
      minimumTemperatures.add(minimumTemperature);
      maximumTemperatures.add(maximumTemperature);
      weatherCodes.add(weatherCode);
    }

    return _DailyWeather(
      dates,
      minimumTemperatures,
      maximumTemperatures,
      weatherCodes,
    );
  }

  Future<http.Response> _get(Uri uri) {
    final request = _client == null ? http.get(uri) : _client.get(uri);
    return request.timeout(_requestTimeout);
  }

  static double? _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}

class _WeatherLocation {
  const _WeatherLocation(this.name, this.latitude, this.longitude);

  final String name;
  final double latitude;
  final double longitude;
}

class _DailyWeather {
  const _DailyWeather(
    this.dates,
    this.minimumTemperatures,
    this.maximumTemperatures,
    this.weatherCodes,
  );

  final List<DateTime> dates;
  final List<double> minimumTemperatures;
  final List<double> maximumTemperatures;
  final List<int> weatherCodes;
}
