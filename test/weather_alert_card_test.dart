import 'dart:convert';

import 'package:app_jar/plant.dart';
import 'package:app_jar/weather_service.dart';
import 'package:app_jar/widgets/weather_alert_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

WeatherService _serviceWithMinimums(List<double> minimums) {
  return WeatherService(
    client: MockClient((request) async {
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
            'time': [
              for (var i = 0; i < minimums.length; i++)
                DateTime.now()
                    .add(Duration(days: i + 1))
                    .toIso8601String()
                    .substring(0, 10),
            ],
            'temperature_2m_min': minimums,
            'temperature_2m_max': [for (final minimum in minimums) minimum + 8],
            'weather_code': [for (var i = 0; i < minimums.length; i++) 0],
          },
        }),
        200,
      );
    }),
  );
}

Future<void> _pumpCard(WidgetTester tester, WeatherService service) async {
  SharedPreferences.setMockInitialValues({'weather_postal_code': '75001'});
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ListView(
          children: [
            WeatherAlertCard(
              plants: const [
                Plant(name: 'Rosier', hardinessTemperatureCelsius: -8),
              ],
              onConfigureLocation: () {},
              service: service,
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Color? _cardColor(WidgetTester tester) {
  final card = tester.widget<Card>(
    find.ancestor(
      of: find.byKey(const ValueKey('weather-alert-card')),
      matching: find.byType(Card),
    ),
  );
  return card.color;
}

void main() {
  testWidgets('extreme risk paints the home card orange', (tester) async {
    await _pumpCard(tester, _serviceWithMinimums([-13]));

    expect(_cardColor(tester), const Color(0xFFF57C00));
    expect(find.text('Alerte froid extrême'), findsOneWidget);
    expect(
      find.textContaining('1 plante sensible · Voir l’alerte'),
      findsOneWidget,
    );
  });

  testWidgets('high risk keeps the error container colors', (tester) async {
    await _pumpCard(tester, _serviceWithMinimums([-8]));

    expect(find.text('Un coup de froid arrive'), findsOneWidget);
  });

  testWidgets('moderate risk uses the tertiary container colors', (
    tester,
  ) async {
    await _pumpCard(tester, _serviceWithMinimums([-7]));

    expect(find.text('Froid à surveiller'), findsOneWidget);
    final colors = Theme.of(
      tester.element(find.byKey(const ValueKey('weather-alert-card'))),
    ).colorScheme;
    expect(_cardColor(tester), colors.tertiaryContainer);
  });

  testWidgets('per-plant risk level upgrades to the worst day', (tester) async {
    // Jour 1 : vigilance (-7 > seuil -8) ; jour 2 : extrême (-13 ≤ -8 - 5).
    await _pumpCard(tester, _serviceWithMinimums([-7, -13]));

    expect(_cardColor(tester), const Color(0xFFF57C00));
    expect(find.text('Alerte froid extrême'), findsOneWidget);
    expect(
      find.textContaining('1 plante sensible · Voir l’alerte'),
      findsOneWidget,
    );
  });
}
