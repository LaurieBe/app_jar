import 'dart:convert';

import 'package:app_jar/plant_scraper_api.dart';
import 'package:app_jar/plant_scraper_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('uses the configured base URI for scraper requests', () async {
    final api = PlantScraperApi(
      baseUri: Uri.parse('http://192.168.1.20:8765'),
      client: MockClient((request) async {
        expect(request.url.host, '192.168.1.20');
        expect(request.url.port, 8765);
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

  test('uses the saved base URL for scraper requests', () async {
    await PlantScraperSettings.saveBaseUrl('http://10.0.2.2:8765');
    final api = PlantScraperApi(
      client: MockClient((request) async {
        expect(request.url.host, '10.0.2.2');
        expect(request.url.port, 8765);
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

  test('submits a search and reports that the API accepted it', () async {
    final api = PlantScraperApi(
      client: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/search');
        expect(request.url.queryParameters['q'], 'magnolia');
        return http.Response(
          jsonEncode({
            'search_id': 'search-123',
            'status': 'queued',
            'phase': 'queued',
            'completed': 0,
            'total': 0,
            'estimated_seconds': 8,
          }),
          202,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(api.close);

    final search = await api.startSearch(' magnolia ');

    expect(search.searchId, 'search-123');
    expect(search.isInProgress, isTrue);
    expect(search.estimatedDuration, const Duration(seconds: 8));
  });

  test('reads search progress and completed results from the API', () async {
    final api = PlantScraperApi(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/search/search-123');
        return http.Response(
          jsonEncode({
            'search_id': 'search-123',
            'status': 'completed',
            'phase': 'completed',
            'completed': 1,
            'total': 1,
            'estimated_seconds': 8,
            'results': [
              {'id': 0, 'name': 'Magnolia étoilé'},
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(api.close);

    final search = await api.getSearchStatus('search-123');

    expect(search.status, 'completed');
    expect(search.isInProgress, isFalse);
    expect(search.results, hasLength(1));
    expect(search.results!.single.name, 'Magnolia étoilé');
  });

  test('loads full plant details for a catalogue result', () async {
    final api = PlantScraperApi(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/search/search-123/plants/2');
        return http.Response(
          jsonEncode({
            'url': 'https://www.promessedefleurs.com/magnolia.html',
            'image_url':
                'https://www.promessedefleurs.com/images/magnolia-thumb.jpg',
            'nom_complet': 'Magnolia étoilé',
            'nom_latin': 'Magnolia stellata',
            'parfum': 'Parfumé',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(api.close);

    final plant = await api.loadPlantDetails('search-123', 2);

    expect(plant.name, 'Magnolia étoilé');
    expect(plant.sourceUrl, 'https://www.promessedefleurs.com/magnolia.html');
    expect(
      plant.imageUrl,
      'https://www.promessedefleurs.com/images/magnolia-thumb.jpg',
    );
    expect(plant.flowerScent, 'Parfumé');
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
              'largeur': '0,75 m',
              'rusticite': "Jusqu'à -18,5°C (zone USDA 7a)",
              'taille': 'Tailler après la floraison.',
              'desc_taille': 'Tailler après la floraison.',
              'exposition': 'Soleil',
              'humidite_sol': 'Frais',
            },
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
    expect(plants.single.heightDescription, '3,5 m');
    expect(plants.single.heightMinimumMeters, 3.5);
    expect(plants.single.heightMaximumMeters, 3.5);
    expect(plants.single.width, '75 cm');
    expect(plants.single.hardinessLabel, '-18,5°C');
    expect(plants.single.hardinessTemperatureCelsius, -18.5);
    expect(plants.single.pruning, isNull);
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
        isA<PlantScraperApiException>().having(
          (error) => error.message,
          'message',
          'Site indisponible',
        ),
      ),
    );
  });
}
