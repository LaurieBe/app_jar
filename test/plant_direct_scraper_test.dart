import 'package:flutter_test/flutter_test.dart';
import 'package:app_jar/plant_direct_scraper.dart';

void main() {
  group('PlantDirectScraper', () {
    test('searchCandidates est une méthode disponible', () {
      final scraper = PlantDirectScraper();
      expect(scraper.searchCandidates, isA<Function>());
    });

    test('scrapePlant est une méthode disponible', () {
      final scraper = PlantDirectScraper();
      expect(scraper.scrapePlant, isA<Function>());
    });

    test('searchAndScrape est une méthode disponible', () {
      final scraper = PlantDirectScraper();
      expect(scraper.searchAndScrape, isA<Function>());
    });
  });
}
