import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_scraper_settings.dart';
import 'package:http/http.dart' as http;

class PlantScraperApi {
  PlantScraperApi({http.Client? client, Uri? baseUri})
    : _client = client ?? http.Client(),
      _baseUri = baseUri == null
          ? PlantScraperSettings.loadBaseUri()
          : Future<Uri>.value(baseUri);

  static const _timeout = Duration(seconds: 8);

  final http.Client _client;
  final Future<Uri> _baseUri;

  Future<Duration> estimateSearchDuration() async {
    final response = await _get(await _uri('/search/estimate'));
    final body = jsonDecode(response.body);
    if (body is! Map<String, dynamic> ||
        body['estimated_seconds'] is! int ||
        (body['estimated_seconds'] as int) <= 0) {
      throw const FormatException('Durée estimée du scraper invalide.');
    }

    return Duration(seconds: body['estimated_seconds'] as int);
  }

  Future<PlantScraperSearchStatus> startSearch(String query) async {
    final response = await _request(
      () async => _client.post(
        await _uri('/search', {'q': query.trim()}),
      ),
      expectedStatusCode: 202,
      timeoutMessage:
          'Aucune confirmation de l’API après 8 secondes. Vérifie '
          'que le serveur est démarré et que le téléphone et le PC sont sur '
          'le même réseau.',
    );
    return _parseSearchStatus(response.body);
  }

  Future<PlantScraperSearchStatus> getSearchStatus(String searchId) async {
    final response = await _get(
      await _uri('/search/${Uri.encodeComponent(searchId)}'),
      timeoutMessage:
          'La recherche a été acceptée, mais son statut ne peut '
          'plus être récupéré. Vérifie la connexion au serveur.',
    );
    return _parseSearchStatus(response.body);
  }

  Future<Plant> loadPlantDetails(String searchId, int candidateId) async {
    final response = await _get(
      await _uri(
        '/search/${Uri.encodeComponent(searchId)}/plants/$candidateId',
      ),
    );
    return _parsePlants([jsonDecode(response.body)]).single;
  }

  Future<List<Plant>> search(String query) async {
    final response = await _get(
      await _uri('/search', {'q': query.trim()}),
    );
    return _parsePlants(jsonDecode(response.body));
  }

  List<PlantScraperCandidate> _parseCandidates(dynamic body) {
    if (body is! List) {
      throw const FormatException(
        'Les résultats du catalogue doivent être une liste.',
      );
    }

    return body.map((record) {
      if (record is! Map<String, dynamic>) {
        throw const FormatException('Un résultat du catalogue est invalide.');
      }
      final id = record['id'];
      final name = record['name'];
      if (id is! int || id < 0 || name is! String || name.trim().isEmpty) {
        throw const FormatException(
          'Un résultat du catalogue ne contient pas les données requises.',
        );
      }
      return PlantScraperCandidate(id: id, name: name);
    }).toList();
  }

  List<Plant> _parsePlants(dynamic body) {
    if (body is! List) {
      throw const FormatException('La réponse du scraper doit être une liste.');
    }

    return body.map((record) {
      if (record is! Map<String, dynamic>) {
        throw const FormatException('Une fiche plante est invalide.');
      }
      final name = record['nom_complet'];
      if (name is! String || name.trim().isEmpty) {
        throw const FormatException('Une fiche plante ne contient pas de nom.');
      }

      return Plant(
        name: name,
        scientificName: _asText(record['nom_latin']),
        sourceUrl: _asText(record['url']),
        imageUrl: _asText(record['image_url']),
        size: _parseHeight(record['hauteur']),
        heightDescription: _asText(record['hauteur']),
        width: _asText(record['largeur']),
        growth: _asText(record['croissance']),
        exposure: _asText(record['exposition']),
        hardiness: _asText(record['rusticite']),
        ph: _asText(record['ph_sol']),
        soil: _asText(record['type_sol']),
        color: _asText(record['couleur_fleur']),
        floweringPeriod: _asText(record['periode_floraison']),
        inflorescenceType: _asText(record['type_inflorescence']),
        persistence: _asText(record['persistance_feuillage']),
        foliageColor: _asText(record['couleur_feuillage']),
        plantingPeriod: _asText(record['periode_plantation']),
        watering: _asText(record['humidite_sol']),
        pruning: _asText(record['taille']),
        pruningDescription: _asText(record['desc_taille']),
        pruningPeriod: _asText(record['periode_taille']),
        comment: _asText(record['description']),
      );
    }).toList();
  }

  PlantScraperSearchStatus _parseSearchStatus(String responseBody) {
    final body = jsonDecode(responseBody);
    if (body is! Map<String, dynamic>) {
      throw const FormatException('Le statut de recherche est invalide.');
    }

    final searchId = body['search_id'];
    final status = body['status'];
    final phase = body['phase'];
    final completed = body['completed'];
    final total = body['total'];
    final estimatedSeconds = body['estimated_seconds'];
    if (searchId is! String ||
        status is! String ||
        phase is! String ||
        completed is! int ||
        total is! int ||
        estimatedSeconds is! int ||
        estimatedSeconds <= 0 ||
        !const {'queued', 'running', 'completed', 'failed'}.contains(status)) {
      throw const FormatException('Le statut de recherche est incomplet.');
    }

    final rawResults = body['results'];
    final results = status == 'completed' ? _parseCandidates(rawResults) : null;
    final error = body['error'];
    if (status == 'failed' && error is! String) {
      throw const FormatException(
        'Le message d’échec de la recherche est absent.',
      );
    }

    return PlantScraperSearchStatus(
      searchId: searchId,
      status: status,
      phase: phase,
      completed: completed,
      total: total,
      estimatedDuration: Duration(seconds: estimatedSeconds),
      results: results,
      error: error is String ? error : null,
    );
  }

  Future<http.Response> _get(Uri uri, {String? timeoutMessage}) async {
    return _request(
      () => _client.get(uri),
      expectedStatusCode: 200,
      timeoutMessage: timeoutMessage,
    );
  }

  Future<http.Response> _request(
    Future<http.Response> Function() send, {
    required int expectedStatusCode,
    String? timeoutMessage,
  }) async {
    late final http.Response response;
    try {
      response = await send().timeout(_timeout);
    } on TimeoutException {
      throw PlantScraperApiException(
        timeoutMessage ??
            'Aucune réponse de l’API après 8 secondes. Vérifie que le serveur '
                'est démarré et que le téléphone et le PC sont sur le même réseau.',
      );
    } on SocketException {
      throw const PlantScraperApiException(
        'API du scraper inaccessible. Vérifie son adresse, le réseau local et '
        'que `python scrapper/api.py` est démarré sur le PC.',
      );
    } on http.ClientException {
      throw const PlantScraperApiException(
        'API du scraper inaccessible. Vérifie son adresse, le réseau local et '
        'que `python scrapper/api.py` est démarré sur le PC.',
      );
    }

    if (response.statusCode != expectedStatusCode) {
      var message = 'Le scraper a répondu avec le code ${response.statusCode}.';
      try {
        final body = jsonDecode(response.body);
        if (body is Map<String, dynamic> && body['error'] is String) {
          message = body['error'] as String;
        }
      } on FormatException {
        // Keep the HTTP status message when the server does not return JSON.
      }
      throw PlantScraperApiException(message);
    }
    return response;
  }

  Future<Uri> _uri(String path, [Map<String, String>? queryParameters]) async {
    return (await _baseUri).replace(
      path: path,
      queryParameters: queryParameters,
    );
  }

  void close() {
    _client.close();
  }

  String? _asText(dynamic value) => value?.toString();

  double? _parseHeight(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is! String) return null;

    final match = RegExp(r'\d+(?:[,.]\d+)?').firstMatch(value);
    return match == null
        ? null
        : double.tryParse(match.group(0)!.replaceAll(',', '.'));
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
