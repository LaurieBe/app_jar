import 'dart:async';
import 'dart:math' as math;

import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_data.dart';
import 'package:app_jar/plant_direct_scraper.dart';

/// API de scraping qui utilise PlantDirectScraper en local.
/// Conserve la même interface publique que l'ancienne version HTTP.
class PlantScraperApi {
  PlantScraperApi({PlantDirectScraper? scraper})
      : _scraper = scraper ?? PlantDirectScraper();

  final PlantDirectScraper _scraper;
  // État local des recherches en cours
  final Map<String, _LocalSearch> _searches = {};

  static const _estimatedSeconds = 5;

  Future<Duration> estimateSearchDuration() async {
    return const Duration(seconds: _estimatedSeconds);
  }

  Future<PlantScraperSearchStatus> startSearch(String query) async {
    final searchId = _generateSearchId();
    final search = _LocalSearch(
      searchId: searchId,
      query: query.trim(),
    );
    _searches[searchId] = search;

    // Lancer la recherche en arrière-plan
    _runSearch(search);

    return PlantScraperSearchStatus(
      searchId: searchId,
      status: 'queued',
      phase: 'queued',
      completed: 0,
      total: 0,
      estimatedDuration: const Duration(seconds: _estimatedSeconds),
    );
  }

  Future<PlantScraperSearchStatus> getSearchStatus(String searchId) async {
    final search = _searches[searchId];
    if (search == null) {
      throw PlantScraperApiException('Recherche introuvable.');
    }
    return search.toStatus();
  }

  Future<Plant> loadPlantDetails(String searchId, int candidateId) async {
    final search = _searches[searchId];
    if (search == null || search.candidates == null) {
      throw PlantScraperApiException('Résultat de recherche introuvable.');
    }

    final candidates = search.candidates!;
    if (candidateId < 0 || candidateId >= candidates.length) {
      throw PlantScraperApiException('Candidat introuvable.');
    }

    final candidate = candidates[candidateId];
    final plantData = await _scraper.scrapePlant(candidate.url);

    if (plantData['nom_complet'] == null) {
      throw PlantScraperApiException('Impossible de charger la fiche plante.');
    }

    return _parsePlant(plantData);
  }

  Future<List<Plant>> search(String query) async {
    // Method legacy - utilise searchAndScrape directement
    final results = await _scraper.searchAndScrape(query.trim(), limit: 5);
    return results
        .where((r) => r['nom_complet'] != null)
        .map((r) => _parsePlant(r))
        .toList();
  }

  void _runSearch(_LocalSearch search) async {
    try {
      search.status = 'running';
      search.phase = 'catalogue';

      final candidates = await _scraper.searchCandidates(search.query);
      final limited = candidates.take(5).toList();

      search.candidates = limited
          .asMap()
          .entries
          .map((e) => _CandidateInfo(
                id: e.key,
                name: e.value['name']!,
                url: e.value['url']!,
              ))
          .toList();
      search.total = limited.length;

      final plants = <Map<String, String?>>[];
      for (var i = 0; i < limited.length; i++) {
        search.phase = 'plant';
        search.completed = i;

        final candidate = limited[i];
        final plant = await _scraper.scrapePlant(candidate['url']!);
        plants.add(plant);

        search.phase = 'scraping';
        search.completed = i + 1;

        if (i < limited.length - 1) {
          await Future.delayed(const Duration(milliseconds: 1000));
        }
      }

      search.status = 'completed';
      search.phase = 'completed';
      search.plants = plants;
    } catch (e) {
      search.status = 'failed';
      search.error = e.toString();
    }
  }

  Plant _parsePlant(Map<String, String?> data) {
    return PlantDataNormalizer.normalize(
      Plant(
        name: data['nom_complet']!,
        scientificName: data['nom_latin'],
        sourceUrl: data['url'],
        imageUrl: data['image_url'],
        heightDescription: data['hauteur'],
        width: data['largeur'],
        growth: data['croissance'],
        exposure: data['exposition'],
        hardiness: data['rusticite'],
        ph: data['ph_sol'],
        soil: data['type_sol'],
        color: data['couleur_fleur'],
        flowerScent: data['parfum'],
        floweringPeriod: data['periode_floraison'],
        inflorescenceType: data['type_inflorescence'],
        persistence: data['persistance_feuillage'],
        foliageColor: data['couleur_feuillage'],
        plantingPeriod: data['periode_plantation'],
        watering: data['humidite_sol'],
        pruning: data['taille'],
        pruningDescription: data['desc_taille'],
        pruningPeriod: data['periode_taille'],
        comment: data['description'],
      ),
    );
  }

  String _generateSearchId() {
    final random = math.Random();
    return List.generate(32, (_) => random.nextInt(16).toRadixString(16)).join();
  }

  void close() {
    // PlantDirectScraper gère ses propres clients HTTP
  }
}

class _CandidateInfo {
  const _CandidateInfo({
    required this.id,
    required this.name,
    required this.url,
  });

  final int id;
  final String name;
  final String url;
}

class _LocalSearch {
  _LocalSearch({
    required this.searchId,
    required this.query,
  });

  final String searchId;
  final String query;

  String status = 'queued';
  String phase = 'queued';
  int completed = 0;
  int total = 0;
  String? error;
  List<_CandidateInfo>? candidates;
  List<Map<String, String?>>? plants;

  PlantScraperSearchStatus toStatus() {
    List<PlantScraperCandidate>? results;
    if (status == 'completed' && candidates != null) {
      results = candidates!
          .map((c) => PlantScraperCandidate(id: c.id, name: c.name))
          .toList();
    }

    return PlantScraperSearchStatus(
      searchId: searchId,
      status: status,
      phase: phase,
      completed: completed,
      total: total,
      estimatedDuration: const Duration(seconds: 5),
      results: results,
      error: error,
    );
  }
}

class PlantScraperSearchStatus {
  const PlantScraperSearchStatus({
    required this.searchId,
    required this.status,
    required this.phase,
    required this.completed,
    required this.total,
    required this.estimatedDuration,
    this.results,
    this.error,
  });

  final String searchId;
  final String status;
  final String phase;
  final int completed;
  final int total;
  final Duration estimatedDuration;
  final List<PlantScraperCandidate>? results;
  final String? error;

  bool get isInProgress => status == 'queued' || status == 'running';
}

class PlantScraperCandidate {
  const PlantScraperCandidate({required this.id, required this.name});

  final int id;
  final String name;
}

class PlantScraperApiException implements Exception {
  const PlantScraperApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
