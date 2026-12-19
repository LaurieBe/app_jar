import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html_parser;
import 'package:html/dom.dart';

/// Prototype de scraper direct depuis l'app Flutter.
/// Aucune dépendance à un serveur Python - tout se fait sur le téléphone.
class PlantDirectScraper {
  static const String _searchBaseUrl =
      'https://www.promessedefleurs.com/search/ajax/suggest/';

  static const Map<String, String> _headers = {
    'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
        'AppleWebKit/537.36 (KHTML, like Gecko) '
        'Chrome/120.0.0.0 Safari/537.36',
  };

  static const Duration _timeout = Duration(seconds: 15);
  static const int _delayBetweenRequestsMs = 1000;

  /// Recherche des candidats plantes via l'API de suggest du site.
  /// Retourne une liste de maps avec 'name' et 'url'.
  Future<List<Map<String, String>>> searchCandidates(String query) async {
    final client = http.Client();
    try {
      final uri = Uri.parse(_searchBaseUrl).replace(
        queryParameters: {'q': query.trim()},
      );

      final response = await client
          .get(uri, headers: _headers)
          .timeout(_timeout);

      if (response.statusCode != 200) {
        throw Exception('Erreur HTTP ${response.statusCode}');
      }

      final List<dynamic> data = jsonDecode(response.body);
      final candidates = <Map<String, String>>[];

      for (final item in data) {
        if (item is Map<String, dynamic> &&
            item['type'] == 'product' &&
            item['url'] is String) {
          final name = item['title'] as String?;
          final url = item['url'] as String;
          if (name != null && name.trim().isNotEmpty) {
            candidates.add({'name': name.trim(), 'url': url});
          }
        }
      }

      return candidates;
    } finally {
      client.close();
    }
  }

  /// Scrape une fiche plante individuelle depuis son URL.
  /// Retourne un map avec toutes les caractéristiques extraites.
  Future<Map<String, String?>> scrapePlant(String url) async {
    final client = http.Client();
    try {
      final response = await client
          .get(Uri.parse(url), headers: _headers)
          .timeout(_timeout);

      if (response.statusCode != 200) {
        return {'url': url, 'error': 'HTTP ${response.statusCode}'};
      }

      final document = html_parser.parse(response.body);
      final plant = <String, String?>{'url': url};

      // Nom complet (h1)
      final h1 = document.querySelector('h1');
      plant['nom_complet'] = h1?.text.trim();

      // Nom latin (h2, en ignorant le span)
      final h2 = document.querySelector('h2');
      if (h2 != null) {
        h2.querySelector('span')?.remove();
        plant['nom_latin'] = h2.text.trim();
      }

      // Image
      plant['image_url'] = _extractImageUrl(document, url);

      // Caractéristiques techniques
      final champsCibles = {
        'hauteur': ['hauteur à maturité'],
        'largeur': ['largeur à maturité'],
        'croissance': ['croissance'],
        'couleur_fleur': ['fleur de couleur'],
        'parfum': ['parfum'],
        'periode_floraison': ['période de floraison'],
        'type_inflorescence': ['inflorescence'],
        'persistance_feuillage': ['persistance feuillage'],
        'couleur_feuillage': ['feuillage de couleur'],
        'periode_plantation': ['période de plantation'],
        'rusticite': ['rusticité'],
        'exposition': ['exposition'],
        'ph_sol': ['ph du sol'],
        'type_sol': ['type de sol'],
        'humidite_sol': ['humidité du sol'],
        'desc_taille': ['descriptif taille'],
        'periode_taille': ['période de taille'],
        'taille': ['taille'],
      };

      for (final champ in champsCibles.keys) {
        plant[champ] = null;
      }

      // Recherche dans les éléments de description/instruction
      final mainContent = document.querySelector('main') ?? document.body;
      if (mainContent != null) {
        for (final elementId in ['description', 'instruction']) {
          final descElem = mainContent.querySelector('#$elementId');
          if (descElem != null) {
            final rows = descElem.querySelectorAll('.u-alternate-rows');
            for (final row in rows) {
              final spans = row.querySelectorAll('span');
              for (final span in spans) {
                final texte = span.text.toLowerCase();
                for (final entry in champsCibles.entries) {
                  final champ = entry.key;
                  if (plant[champ] != null) continue; // déjà trouvé

                  for (final mot in entry.value) {
                    if (texte.contains(mot) && texte.length < 200) {
                      // Prendre le texte du frère suivant
                      String? valeur;
                      final suivant = span.nextElementSibling;
                      if (suivant != null) {
                        valeur = suivant.text.trim();
                      }
                      if (valeur == null || valeur.isEmpty) {
                        valeur = span.text.trim();
                      }
                      final valeurNonNull = valeur!;
                      plant[champ] = valeurNonNull.length > 300
                          ? valeurNonNull.substring(0, 300)
                          : valeurNonNull;
                      break;
                    }
                  }
                  if (plant[champ] != null) break;
                }
              }
            }
          }
        }
      }

      // Description
      String? description;
      for (final className in [
        'description',
        'product-description',
        'desc',
        'detail'
      ]) {
        final bloc = document.querySelector('[class*="$className"]');
        if (bloc != null) {
          description = bloc.text.trim();
          break;
        }
      }

      if (description == null) {
        final paragraphes = document
            .querySelectorAll('p')
            .map((p) => p.text.trim())
            .where((t) => t.length > 100)
            .take(3);
        if (paragraphes.isNotEmpty) {
          description = paragraphes.join(' ');
        }
      }

      plant['description'] = description != null && description.length > 1000
          ? description.substring(0, 1000)
          : description;

      return plant;
    } finally {
      client.close();
    }
  }

  String? _extractImageUrl(Document document, String pageUrl) {
    // Chercher une image avec itemprop="image"
    final img = document.querySelector('img[itemprop="image"]');
    String? imageUrl;

    if (img != null) {
      final srcset = img.attributes['data-srcset'] ?? img.attributes['srcset'];
      if (srcset != null) {
        imageUrl = _selectSrcsetImage(srcset);
      }
      imageUrl ??= img.attributes['data-src'] ?? img.attributes['src'];
    }

    // Fallback sur les meta tags
    if (imageUrl == null) {
      for (final attr in [
        'og:image:secure_url',
        'og:image',
        'twitter:image'
      ]) {
        final meta = document.querySelector('meta[property="$attr"], meta[name="$attr"]');
        if (meta != null && meta.attributes['content'] != null) {
          imageUrl = meta.attributes['content'];
          break;
        }
      }
    }

    if (imageUrl == null) return null;

    // Résoudre l'URL relative
    try {
      final baseUri = Uri.parse(pageUrl);
      final absoluteUri = baseUri.resolve(imageUrl);
      if (absoluteUri.scheme == 'https') {
        return absoluteUri.toString();
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  String? _selectSrcsetImage(String srcset) {
    final candidates = <(int, String)>[];
    for (final source in srcset.split(',')) {
      final parts = source.trim().split(RegExp(r'\s+'));
      if (parts.length < 2) continue;
      final widthMatch = RegExp(r'(\d+)w').firstMatch(parts[1]);
      if (widthMatch != null) {
        candidates.add((int.parse(widthMatch.group(1)!), parts[0]));
      }
    }

    if (candidates.isEmpty) return null;

    final smallCandidates = candidates.where((c) => c.$1 <= 720).toList();
    if (smallCandidates.isNotEmpty) {
      smallCandidates.sort((a, b) => b.$1.compareTo(a.$1));
      return smallCandidates.first.$2;
    }

    candidates.sort((a, b) => a.$1.compareTo(b.$1));
    return candidates.first.$2;
  }

  /// Recherche complète : candidates + scraping de chaque fiche.
  /// Avec un délai entre les requêtes pour être respectueux du site.
  Future<List<Map<String, String?>>> searchAndScrape(
    String query, {
    void Function(String phase, int completed, int total)? onProgress,
    int limit = 5,
  }) async {
    onProgress?.call('catalogue', 0, 0);

    final candidates = await searchCandidates(query);
    final limited = candidates.take(limit).toList();

    final results = <Map<String, String?>>[];
    onProgress?.call('scraping', 0, limited.length);

    for (var i = 0; i < limited.length; i++) {
      onProgress?.call('plant', i, limited.length);
      final candidate = limited[i];
      final plant = await scrapePlant(candidate['url']!);
      results.add(plant);
      onProgress?.call('scraping', i + 1, limited.length);

      if (i < limited.length - 1) {
        await Future.delayed(
            const Duration(milliseconds: _delayBetweenRequestsMs));
      }
    }

    return results;
  }
}
