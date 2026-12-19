import 'package:app_jar/plant_scraper_api.dart';
import 'package:app_jar/plant_search_results.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('OnlinePlantSearchResults s affine sans crash', (tester) async {
    final api = PlantScraperApi();
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OnlinePlantSearchResults(
            candidates: const [
              PlantScraperCandidate(id: 0, name: 'Test Plant'),
            ],
            searchId: 'test-search-id',
            scraperApi: api,
          ),
        ),
      ),
    );

    expect(find.text('Test Plant'), findsOneWidget);
  });
}
