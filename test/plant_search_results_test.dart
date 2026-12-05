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
      client: MockClient((request) async {
        expect(request.url.path, '/search/search-123/plants/0');
        return http.Response(
          jsonEncode({
            'url': 'https://www.promessedefleurs.com/magnolia.html',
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
    await tester.pumpAndSettle();

    expect(find.text('Magnolia étoilé'), findsOneWidget);
    expect(find.text('Magnolia stellata'), findsOneWidget);
    expect(find.text('Soleil'), findsOneWidget);
    expect(find.text('Ajouter à ma collection'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
