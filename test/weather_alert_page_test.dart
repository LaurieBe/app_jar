import 'dart:convert';

import 'package:app_jar/plant.dart';
import 'package:app_jar/weather_alert_page.dart';
import 'package:app_jar/weather_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _plants = [
  Plant(
    name: 'Rosier',
    hardinessTemperatureCelsius: -8,
    imageUrl: 'https://exemple.com/r.jpg',
    sourceUrl: 'https://exemple.com/rosier',
  ),
  Plant(
    name: 'Camélia',
    hardinessTemperatureCelsius: -10,
    imageUrl: 'https://exemple.com/c.jpg',
    sourceUrl: 'https://exemple.com/camelia',
  ),
  Plant(name: 'Plante inconnue'),
];

DateTime _day(int offset) => DateTime.now().add(Duration(days: offset));

WeatherForecast _forecast({bool withRisk = true}) {
  return WeatherForecast(
    locationName: 'Paris',
    postalCode: '75001',
    latitude: 48.85,
    longitude: 2.35,
    plantsWithoutHardinessCount: 1,
    days: [
      WeatherRiskDay(
        date: _day(1),
        minimumTemperatureCelsius: withRisk ? -8 : 5,
        maximumTemperatureCelsius: 2,
        weatherCode: 0,
        plantRisks: withRisk
            ? const [
                PlantWeatherRisk(
                  plantName: 'Rosier',
                  hardinessTemperatureCelsius: -8,
                  level: PlantWeatherRiskLevel.high,
                  imageUrl: 'https://exemple.com/r.jpg',
                  sourceUrl: 'https://exemple.com/rosier',
                ),
                PlantWeatherRisk(
                  plantName: 'Camélia',
                  hardinessTemperatureCelsius: -10,
                  level: PlantWeatherRiskLevel.high,
                  imageUrl: 'https://exemple.com/c.jpg',
                  sourceUrl: 'https://exemple.com/camelia',
                ),
              ]
            : const [],
      ),
      WeatherRiskDay(
        date: _day(2),
        minimumTemperatureCelsius: 5,
        maximumTemperatureCelsius: 9,
        weatherCode: 1,
        plantRisks: const [],
      ),
      WeatherRiskDay(
        date: _day(3),
        minimumTemperatureCelsius: 6,
        maximumTemperatureCelsius: 10,
        weatherCode: 3,
        plantRisks: const [],
      ),
      WeatherRiskDay(
        date: _day(4),
        minimumTemperatureCelsius: 7,
        maximumTemperatureCelsius: 11,
        weatherCode: 2,
        plantRisks: const [],
      ),
    ],
  );
}

WeatherService _failingService() {
  return WeatherService(
    client: MockClient((request) async => http.Response('erreur serveur', 500)),
  );
}

/// Prévision à une seule plante : [minimums] donne les minimales des 4 jours,
/// le niveau de risque est calculé comme dans [WeatherService].
WeatherForecast _singlePlantForecast(Plant plant, List<double> minimums) {
  final threshold = plant.hardinessTemperatureCelsius!;
  PlantWeatherRiskLevel? levelFor(double minimum) {
    if (minimum <= threshold - 5) return PlantWeatherRiskLevel.extreme;
    if (minimum <= threshold) return PlantWeatherRiskLevel.high;
    if (minimum <= threshold + 2) return PlantWeatherRiskLevel.moderate;
    return null;
  }

  return WeatherForecast(
    locationName: 'Paris',
    postalCode: '75001',
    plantsWithoutHardinessCount: 0,
    days: [
      for (var i = 0; i < 4; i++)
        WeatherRiskDay(
          date: _day(i + 1),
          minimumTemperatureCelsius: minimums[i],
          maximumTemperatureCelsius: minimums[i] + 8,
          weatherCode: 0,
          plantRisks: [
            if (levelFor(minimums[i]) case final level?)
              PlantWeatherRisk(
                plantName: plant.name,
                hardinessTemperatureCelsius: threshold,
                level: level,
                imageUrl: plant.imageUrl,
                sourceUrl: plant.sourceUrl,
              ),
          ],
        ),
    ],
  );
}

ColorScheme _schemeOf(WidgetTester tester) {
  return Theme.of(tester.element(find.byType(Scaffold))).colorScheme;
}

Future<void> _pumpPage(
  WidgetTester tester, {
  required WeatherService service,
  WeatherForecast? forecast,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: WeatherAlertPage(
        plants: _plants,
        forecast: forecast ?? _forecast(),
        service: service,
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('summary stays calm when no risk is forecasted', (tester) async {
    await _pumpPage(
      tester,
      service: _failingService(),
      forecast: _forecast(withRisk: false),
    );

    expect(find.text('MÉTÉO DES PLANTES'), findsOneWidget);
    expect(
      find.text(
        'Aucun risque sous les seuils de rusticité prévu dans les 4 prochains jours.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('summary raises a frost alert with sensitive plant count', (
    tester,
  ) async {
    await _pumpPage(tester, service: _failingService());

    expect(find.textContaining('RISQUE DE FROID'), findsOneWidget);
    expect(find.textContaining('2 plantes sensibles'), findsOneWidget);
  });

  testWidgets('day cards show a risk badge and tap opens alerts section', (
    tester,
  ) async {
    await _pumpPage(tester, service: _failingService());

    expect(find.text('2'), findsOneWidget);

    final dayCard = find.ancestor(
      of: find.text('2'),
      matching: find.byType(InkWell),
    );
    await tester.tap(dayCard.first);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('day risk badge stays centered on its card', (tester) async {
    await _pumpPage(tester, service: _failingService());

    final badge = find.ancestor(
      of: find.text('2'),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            (widget.decoration as BoxDecoration?)?.borderRadius ==
                BorderRadius.circular(999),
      ),
    );
    final card = find.ancestor(
      of: badge,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Material &&
            widget.color == _schemeOf(tester).errorContainer,
      ),
    );

    // La pastille reste en haut à droite…
    final badgeRect = tester.getRect(badge);
    final cardRect = tester.getRect(card);
    expect(badgeRect.right, lessThanOrEqualTo(cardRect.right));
    expect(badgeRect.top, greaterThanOrEqualTo(cardRect.top - 1));

    // …et le contenu (température minimale) reste centré sur la carte.
    final minimum = find.text('-8°');
    final contentRect = tester.getRect(minimum);
    expect(
      (contentRect.center.dx - cardRect.center.dx).abs(),
      lessThan(1),
    );
  });

  testWidgets('refresh failure shows a banner with a retry button', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'weather_postal_code': '75001'});
    await _pumpPage(tester, service: _failingService());

    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();

    expect(find.textContaining('localisation météo'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('retry button recovers after a successful refresh', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'weather_postal_code': '75001'});
    var shouldFail = true;
    final service = WeatherService(
      client: MockClient((request) async {
        if (shouldFail) return http.Response('erreur serveur', 500);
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
              'time': [DateTime.now().toIso8601String().substring(0, 10)],
              'temperature_2m_min': [5],
              'temperature_2m_max': [9],
              'weather_code': [0],
            },
          }),
          200,
        );
      }),
    );
    await _pumpPage(tester, service: service);

    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(find.textContaining('localisation météo'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(find.textContaining('localisation météo'), findsNothing);
  });

  testWidgets('pull-to-refresh indicator wraps the page content', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'weather_postal_code': '75001'});
    await _pumpPage(tester, service: _failingService());

    expect(find.byType(RefreshIndicator), findsOneWidget);
  });

  testWidgets('footer keeps attribution text without being a link', (
    tester,
  ) async {
    await _pumpPage(tester, service: _failingService());

    final footer = find.textContaining('Prévisions Open-Meteo');
    await tester.scrollUntilVisible(footer, 200);
    expect(footer, findsOneWidget);
    expect(
      find.ancestor(of: footer, matching: find.byType(InkWell)),
      findsNothing,
    );
  });

  testWidgets('shelter hint is removed', (tester) async {
    await _pumpPage(tester, service: _failingService());

    await tester.scrollUntilVisible(find.text('Vos plantes sensibles'), 200);
    expect(find.textContaining('Si elles sont dehors'), findsNothing);
  });

  testWidgets('extreme risk is the only state painted orange', (tester) async {
    const orange = Color(0xFFF57C00);
    await _pumpPage(
      tester,
      service: _failingService(),
      forecast: _singlePlantForecast(
        const Plant(
          name: 'Rosier',
          hardinessTemperatureCelsius: -8,
          imageUrl: 'https://exemple.com/r.jpg',
          sourceUrl: 'https://exemple.com/rosier',
        ),
        [-13, 5, 5, 5],
      ),
    );

    expect(find.textContaining('FROID EXTRÊME'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            (widget.decoration as BoxDecoration?)?.color == orange,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Material && widget.color == orange,
      ),
      findsOneWidget,
    );
  });

  testWidgets('moderate risk uses the tertiary container color', (
    tester,
  ) async {
    await _pumpPage(
      tester,
      service: _failingService(),
      forecast: _singlePlantForecast(
        const Plant(
          name: 'Rosier',
          hardinessTemperatureCelsius: -8,
          imageUrl: 'https://exemple.com/r.jpg',
          sourceUrl: 'https://exemple.com/rosier',
        ),
        [-7, 5, 5, 5],
      ),
    );
    final tertiaryContainer = _schemeOf(tester).tertiaryContainer;

    expect(find.textContaining('VIGILANCE AU FROID'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            (widget.decoration as BoxDecoration?)?.color == tertiaryContainer,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Material && widget.color == tertiaryContainer,
      ),
      findsOneWidget,
    );
  });

  testWidgets('high risk uses the error container color', (tester) async {
    await _pumpPage(
      tester,
      service: _failingService(),
      forecast: _singlePlantForecast(
        const Plant(
          name: 'Rosier',
          hardinessTemperatureCelsius: -8,
          imageUrl: 'https://exemple.com/r.jpg',
          sourceUrl: 'https://exemple.com/rosier',
        ),
        [-8, 5, 5, 5],
      ),
    );
    final errorContainer = _schemeOf(tester).errorContainer;

    expect(find.textContaining('RISQUE DE FROID'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            (widget.decoration as BoxDecoration?)?.color == errorContainer,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Material && widget.color == errorContainer,
      ),
      findsOneWidget,
    );
  });

  testWidgets('riskless days stay neutral with muted icons', (tester) async {
    await _pumpPage(
      tester,
      service: _failingService(),
      forecast: _singlePlantForecast(
        const Plant(
          name: 'Rosier',
          hardinessTemperatureCelsius: -8,
          imageUrl: 'https://exemple.com/r.jpg',
          sourceUrl: 'https://exemple.com/rosier',
        ),
        [5, 5, 5, 5],
      ),
    );
    final scheme = _schemeOf(tester);

    expect(find.textContaining('MÉTÉO DES PLANTES'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Material && widget.color == scheme.surfaceContainerLowest,
      ),
      findsWidgets,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Icon && widget.color == scheme.onSurfaceVariant,
      ),
      findsWidgets,
    );
  });

  testWidgets('extreme plant alert line uses the orange content color', (
    tester,
  ) async {
    await _pumpPage(
      tester,
      service: _failingService(),
      forecast: _singlePlantForecast(
        const Plant(
          name: 'Rosier',
          hardinessTemperatureCelsius: -8,
          imageUrl: 'https://exemple.com/r.jpg',
          sourceUrl: 'https://exemple.com/rosier',
        ),
        [-13, 5, 5, 5],
      ),
    );

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Icon &&
            widget.color == const Color(0xFF2D1600) &&
            widget.size == 14,
      ),
      findsOneWidget,
    );
  });
}
