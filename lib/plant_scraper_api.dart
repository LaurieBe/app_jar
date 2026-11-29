import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_jar/plant.dart';
import 'package:http/http.dart' as http;

class PlantScraperApi {
  PlantScraperApi({http.Client? client}) : _client = client ?? http.Client();

  static const _host = '10.0.2.2';
  static const _port = 8765;
  static const _timeout = Duration(seconds: 100);

  final http.Client _client;

  Future<Duration> estimateSearchDuration() async {
    final response = await _get(_uri('/search/estimate'));
    final body = jsonDecode(response.body);
    if (body is! Map<String, dynamic> ||
        body['estimated_seconds'] is! int ||
        (body['estimated_seconds'] as int) <= 0) {
      throw const FormatException('Durée estimée du scraper invalide.');
    }

    return Duration(seconds: body['estimated_seconds'] as int);
  }

  Future<List<Plant>> search(String query) async {
    final response = await _get(
      _uri('/search', {'q': query.trim()}),
    );
    final body = jsonDecode(response.body);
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

  Future<http.Response> _get(Uri uri) async {
    late final http.Response response;
    try {
      response = await _client.get(uri).timeout(_timeout);
    } on TimeoutException {
      throw const PlantScraperApiException(
        'Le scraper ne répond pas. Vérifie que le serveur local est démarré.',
      );
    } on SocketException {
      throw const PlantScraperApiException(
        'API du scraper inaccessible. Lance `python scrapper/api.py` sur le PC.',
      );
    } on http.ClientException {
      throw const PlantScraperApiException(
        'API du scraper inaccessible. Lance `python scrapper/api.py` sur le PC.',
      );
    }

    if (response.statusCode != 200) {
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

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    return Uri(
      scheme: 'http',
      host: _host,
      port: _port,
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

class PlantScraperApiException implements Exception {
  const PlantScraperApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
