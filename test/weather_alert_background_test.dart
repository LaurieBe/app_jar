import 'package:app_jar/weather_alert_background.dart';
import 'package:app_jar/weather_service.dart';
import 'package:flutter_test/flutter_test.dart';

WeatherForecast _forecast(List<WeatherRiskDay> days) {
  return WeatherForecast(
    locationName: 'Paris',
    postalCode: '75001',
    days: days,
    plantsWithoutHardinessCount: 0,
  );
}

WeatherRiskDay _day(
  DateTime date,
  double minimumTemperatureCelsius,
  List<PlantWeatherRisk> plantRisks,
) {
  return WeatherRiskDay(
    date: date,
    minimumTemperatureCelsius: minimumTemperatureCelsius,
    maximumTemperatureCelsius: minimumTemperatureCelsius + 10,
    weatherCode: 0,
    plantRisks: plantRisks,
  );
}

void main() {
  test('returns null when no plant is at risk in the visible days', () {
    final forecast = _forecast([
      _day(DateTime(2026, 12, 8), -2, const []),
      _day(DateTime(2026, 12, 9), 4, const []),
    ]);

    expect(buildFrostAlertMessage(forecast), isNull);
  });

  test('builds a message from the first risky day', () {
    final forecast = _forecast([
      _day(DateTime(2026, 12, 8), 6, const []),
      _day(DateTime(2026, 12, 9), -3, const [
        PlantWeatherRisk(
          plantName: 'Olivier',
          hardinessTemperatureCelsius: -5,
          level: PlantWeatherRiskLevel.high,
        ),
      ]),
      _day(DateTime(2026, 12, 10), -1, const [
        PlantWeatherRisk(
          plantName: 'Romarin',
          hardinessTemperatureCelsius: -7,
          level: PlantWeatherRiskLevel.moderate,
        ),
      ]),
    ]);

    final message = buildFrostAlertMessage(forecast);

    expect(message, isNotNull);
    expect(message!.title, 'Froid à prévoir : plantes à protéger');
    expect(message.body, contains('Minimale de -3°'));
    expect(message.body, contains('2 plantes sensibles'));
    expect(message.body, contains('Mettez-les à l’abri'));
  });

  test('builds an extreme message when only extreme risks exist', () {
    final forecast = _forecast([
      _day(DateTime(2026, 12, 8), -13, const [
        PlantWeatherRisk(
          plantName: 'Olivier',
          hardinessTemperatureCelsius: -3,
          level: PlantWeatherRiskLevel.extreme,
        ),
      ]),
    ]);

    final message = buildFrostAlertMessage(forecast);

    expect(message, isNotNull);
    expect(message!.title, 'Alerte froid extrême');
    expect(message.body, contains('1 plante sensible'));
    expect(message.body, contains('Mettez-les à l’abri'));
  });

  test('builds a vigilance message without high risk', () {
    final forecast = _forecast([
      _day(DateTime(2026, 12, 8), -1, const [
        PlantWeatherRisk(
          plantName: 'Romarin',
          hardinessTemperatureCelsius: -7,
          level: PlantWeatherRiskLevel.moderate,
        ),
      ]),
    ]);

    final message = buildFrostAlertMessage(forecast);

    expect(message, isNotNull);
    expect(message!.title, 'Vigilance au froid sur vos plantes');
    expect(message.body, isNot(contains('à l’abri')));
  });
}
