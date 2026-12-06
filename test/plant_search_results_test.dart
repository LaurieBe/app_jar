import 'dart:convert';

import 'package:app_jar/plant_scraper_api.dart';
import 'package:app_jar/plant_search_results.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('catalogue results can be selected and opened in preview', (
    tester,
  ) async {
    final api = PlantScraperApi(
      baseUri: Uri.parse('http://127.0.0.1:8765'),
      client: MockClient((request) async {
        expect(request.url.path, '/search/search-123/plants/0');
        return http.Response(
          jsonEncode({
            'url': 'https://www.promessedefleurs.com/magnolia.html',
            'image_url':
                'https://www.promessedefleurs.com/images/magnolia-thumb.jpg',
            'nom_complet': 'Magnolia étoilé',
            'nom_latin': 'Magnolia stellata',
            'hauteur': '3 m',
            'exposition': 'Soleil',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: OnlinePlantSearchResults(
          candidates: const [
            PlantScraperCandidate(id: 0, name: 'Magnolia étoilé'),
          ],
          searchId: 'search-123',
          scraperApi: api,
        ),
      ),
    );

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(find.text('Charger et ajouter 1 plante(s)'), findsOneWidget);

    await tester.tap(find.byTooltip('Aperçu de Magnolia étoilé'));
    for (
      var attempt = 0;
      attempt < 10 &&
          find.byKey(const ValueKey('plant-thumbnail')).evaluate().isEmpty;
      attempt++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump();

    expect(find.text('Magnolia étoilé'), findsWidgets);
    expect(find.byKey(const ValueKey('plant-thumbnail')), findsOneWidget);
    expect(find.text('Ajouter à ma collection'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
