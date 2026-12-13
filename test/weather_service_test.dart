import 'dart:convert';

import 'package:app_jar/plant.dart';
import 'package:app_jar/weather_service.dart';
import 'package:app_jar/weather_icons.dart';
import 'package:app_jar/widgets/weather_alert_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'matches postal code and classifies forecast cold-risk levels',
    () async {
      late MockClient client;
      client = MockClient((request) async {
        if (request.url.host == 'geocoding-api.open-meteo.com') {
          expect(request.url.queryParameters['name'], '75001');
          expect(request.url.queryParameters['countryCode'], 'FR');
          return http.Response(
            jsonEncode({
              'results': [
                {
                  'name': 'Paris',
                  'country_code': 'FR',
                  'postcodes': ['75001'],
                  'latitude': 48.85,
                  'longitude': 2.35,
                },
              ],
            }),
            200,
          );
        }

        expect(request.url.host, 'api.open-meteo.com');
        expect(
          request.url.queryParameters['daily'],
          'temperature_2m_min,temperature_2m_max,weather_code',
        );
        expect(request.url.queryParameters['forecast_days'], '7');
        return http.Response(
          jsonEncode({
            'daily': {
              'time': ['2026-12-08', '2026-12-09', '2026-12-10'],
              'temperature_2m_min': [-8, -6, -5],
              'temperature_2m_max': [1, 2, 4],
              'weather_code': [0, 1, 3],
            },
          }),
          200,
        );
      });
      addTearDown(client.close);

      final forecast = await WeatherService(client: client)
          .loadForecast('75001', const [
            Plant(name: 'Rose', hardinessTemperatureCelsius: -8),
            Plant(name: 'Camélia', hardinessTemperatureCelsius: -10),
            Plant(name: 'Olivier', hardinessTemperatureCelsius: -3),
            Plant(name: 'Plante inconnue'),
          ]);

      expect(forecast.locationName, 'Paris');
      expect(forecast.plantsWithoutHardinessCount, 1);
      expect(forecast.days, hasLength(3));
      expect(forecast.days.first.maximumTemperatureCelsius, 1);
      expect(forecast.days.first.weatherCode, 0);
      expect(forecast.days[0].plantRisks, hasLength(3));
      expect(forecast.days[0].plantRisks[0].level, PlantWeatherRiskLevel.high);
      expect(
        forecast.days[0].plantRisks[1].level,
        PlantWeatherRiskLevel.moderate,
      );
      expect(
        forecast.days[0].plantRisks[2].level,
        PlantWeatherRiskLevel.extreme,
      );
      expect(forecast.days[1].plantRisks, hasLength(2));
      expect(
        forecast.days[1].plantRisks[0].level,
        PlantWeatherRiskLevel.moderate,
      );
      expect(forecast.days[1].plantRisks[1].level, PlantWeatherRiskLevel.high);
      expect(forecast.days[2].plantRisks, hasLength(1));
      expect(
        forecast.days[2].plantRisks.single.level,
        PlantWeatherRiskLevel.high,
      );
    },
  );

  test('rejects postal codes that are not five digits', () async {
    final client = MockClient((_) async {
      fail('A request should not be made for an invalid postal code.');
    });
    addTearDown(client.close);

    await expectLater(
      WeatherService(client: client).loadForecast('7500', const []),
      throwsFormatException,
    );
  });

  test('maps WMO weather codes to the requested weather symbols', () {
    const iconsByWeatherCode = {
      0: Symbols.clear_day,
      1: Symbols.partly_cloudy_day,
      2: Symbols.partly_cloudy_day,
      3: Symbols.cloud,
      45: Symbols.mist,
      48: Symbols.mist,
      51: Symbols.rainy,
      67: Symbols.rainy,
      71: Symbols.weather_snowy,
      86: Symbols.weather_snowy,
      95: Symbols.thunderstorm,
      96: Symbols.thunderstorm,
      97: Symbols.storm,
      99: Symbols.storm,
    };

    for (final entry in iconsByWeatherCode.entries) {
      expect(
        weatherIconForConditions(
          minimumTemperatureCelsius: 8,
          weatherCode: entry.key,
        ),
        entry.value,
      );
    }

    expect(
      weatherIconForConditions(minimumTemperatureCelsius: -0.1, weatherCode: 0),
      Symbols.ac_unit,
    );
    for (final temperature in [0.0, 5.0]) {
      expect(
        weatherIconForConditions(
          minimumTemperatureCelsius: temperature,
          weatherCode: 0,
        ),
        Symbols.thermometer_alert,
      );
    }
    expect(
      weatherIconForConditions(minimumTemperatureCelsius: 5.1, weatherCode: 0),
      Symbols.clear_day,
    );
  });

  testWidgets('shows high and moderate risks in the weather alert card', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 780));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });
    SharedPreferences.setMockInitialValues({'weather_postal_code': '75001'});
    final client = MockClient((request) async {
      if (request.url.host == 'geocoding-api.open-meteo.com') {
        return http.Response(
          jsonEncode({
            'results': [
              {
                'name': 'Paris',
                'country_code': 'FR',
                'postcodes': ['75001'],
                'latitude': 48.85,
                'longitude': 2.35,
              },
            ],
          }),
          200,
        );
      }

      return http.Response(
        jsonEncode({
          'daily': {
            'time': ['2026-12-08', '2026-12-09'],
            'temperature_2m_min': [-8, -6],
            'temperature_2m_max': [1, 2],
            'weather_code': [1, 2],
          },
        }),
        200,
      );
    });

    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              WeatherAlertCard(
                plants: const [
                  Plant(name: 'Rose', hardinessTemperatureCelsius: -8),
                  Plant(name: 'Camélia', hardinessTemperatureCelsius: -10),
                ],
                onConfigureLocation: _doNothing,
                service: WeatherService(client: client),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Un coup de froid arrive'), findsOneWidget);
    expect(find.textContaining('2 plantes sensibles'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('weather-alert-card')));
    await tester.pumpAndSettle();

    expect(find.text('Alerte météo'), findsOneWidget);
    expect(find.text('Les 4 prochains jours'), findsOneWidget);
    expect(find.text('Vos plantes sensibles'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Sensible sous -10°'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

void _doNothing() {}
