import 'package:app_jar/plant_scraper_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PlantScraperApi - Direct Scraper', () {
    test('startSearch retourne un statut initial queued', () async {
      final api = PlantScraperApi();
      addTearDown(api.close);

      final search = await api.startSearch('magnolia');

      expect(search.searchId, isNotEmpty);
      expect(search.searchId.length, 32);
      expect(search.status, 'queued');
      expect(search.isInProgress, isTrue);
      expect(search.estimatedDuration.inSeconds, 5);
    });

    test('estimateSearchDuration retourne 5 secondes', () async {
      final api = PlantScraperApi();
      addTearDown(api.close);

      final duration = await api.estimateSearchDuration();

      expect(duration, const Duration(seconds: 5));
    });

    test('getSearchStatus retourne une erreur pour recherche inexistante', () async {
      final api = PlantScraperApi();
      addTearDown(api.close);

      expect(
        () => api.getSearchStatus('nonexistent'),
        throwsA(isA<PlantScraperApiException>()),
      );
    });

    test('startSearch puis getSearchStatus retourne le meme searchId', () async {
      final api = PlantScraperApi();
      addTearDown(api.close);

      final search = await api.startSearch('test');
      final status = await api.getSearchStatus(search.searchId);

      expect(status.searchId, search.searchId);
      expect(status.status, isIn(['queued', 'running', 'completed', 'failed']));
    });
  });
}
