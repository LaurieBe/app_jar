import 'dart:convert';

import 'package:app_jar/plant_scraper_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('estimate uses the scraper delay returned by the local API', () async {
    final api = PlantScraperApi(
      client: MockClient((request) async {
        expect(request.url.path, '/search/estimate');
        return http.Response(
          jsonEncode({'estimated_seconds': 8}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(api.close);

    expect(await api.estimateSearchDuration(), const Duration(seconds: 8));
  });

  test('search sends the query and maps scraper results to plants', () async {
    final api = PlantScraperApi(
      client: MockClient((request) async {
        expect(request.url.path, '/search');
        expect(request.url.queryParameters['q'], 'magnolia');
        return http.Response(
          jsonEncode([
            {
              'url': 'https://example.test/magnolia',
              'nom_complet': 'Magnolia étoilé',
              'nom_latin': 'Magnolia stellata',
              'hauteur': '3,5 m',
              'exposition': 'Soleil',
              'humidite_sol': 'Frais',
            }
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(api.close);

    final plants = await api.search(' magnolia ');

    expect(plants, hasLength(1));
    expect(plants.single.name, 'Magnolia étoilé');
    expect(plants.single.scientificName, 'Magnolia stellata');
    expect(plants.single.sourceUrl, 'https://example.test/magnolia');
    expect(plants.single.size, 3.5);
    expect(plants.single.watering, 'Frais');
  });

  test('search surfaces API error messages', () async {
    final api = PlantScraperApi(
      client: MockClient((request) async {
        return http.Response(
          jsonEncode({'error': 'Site indisponible'}),
          502,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(api.close);

    expect(
      () => api.search('magnolia'),
      throwsA(
        isA<PlantScraperApiException>()
            .having((error) => error.message, 'message', 'Site indisponible'),
      ),
    );
  });
}
