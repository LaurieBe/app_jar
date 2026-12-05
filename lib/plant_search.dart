import 'dart:async';

import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_list_view.dart';
import 'package:app_jar/plant_scraper_api.dart';
import 'package:app_jar/plant_search_results.dart';
import 'package:flutter/material.dart';

class PlantSearchDelegate extends SearchDelegate<void> {
  PlantSearchDelegate({
    required this.plantList,
    this.onPlantSaved,
  });

  final List<Plant> plantList;
  final ValueChanged<Plant>? onPlantSaved;

  @override
  String get searchFieldLabel => 'Rechercher une plante';

  @override
  List<Widget> buildActions(BuildContext context) {
    if (query.isEmpty) return [];
    return [
      IconButton(
        tooltip: 'Effacer',
        icon: const Icon(Icons.clear),
        onPressed: () => query = '',
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      tooltip: 'Retour',
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildSearchContent();
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchContent();
  }

  Widget _buildSearchContent() {
    final searchText = query.trim();
    if (searchText.isEmpty) {
      return PlantListView(
        plantList: plantList,
        emptyMessage: 'Aucune plante dans la collection.',
      );
    }

    final normalizedQuery = searchText.toLowerCase();
    final localResults = plantList.where((plant) {
      return plant.name.toLowerCase().contains(normalizedQuery) ||
          (plant.scientificName?.toLowerCase().contains(normalizedQuery) ??
              false);
    }).toList();

    if (localResults.isNotEmpty) {
      return PlantListView(
        plantList: localResults,
        emptyMessage: 'Aucune plante locale correspondante.',
      );
    }

    return _OnlineSearchPrompt(
      key: ValueKey(searchText),
      query: searchText,
      onPlantSaved: onPlantSaved,
    );
  }
}

class _OnlineSearchPrompt extends StatefulWidget {
  const _OnlineSearchPrompt({
    super.key,
    required this.query,
    this.onPlantSaved,
  });

  final String query;
  final ValueChanged<Plant>? onPlantSaved;

  @override
  State<_OnlineSearchPrompt> createState() => _OnlineSearchPromptState();
}

class _OnlineSearchPromptState extends State<_OnlineSearchPrompt> {
  late final PlantScraperApi _scraperApi;
  Timer? _progressTimer;
  DateTime? _startedAt;
  Duration _estimatedDuration = const Duration(seconds: 5);
  Duration _elapsed = Duration.zero;
  List<PlantScraperCandidate>? _results;
  String? _searchId;
  String? _error;
  String _statusMessage = 'Préparation de la recherche…';
  double? _progress;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _scraperApi = PlantScraperApi();
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _scraperApi.close();
    super.dispose();
  }

  Future<void> _startOnlineSearch() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _error = null;
      _results = null;
      _elapsed = Duration.zero;
      _progress = null;
      _statusMessage = 'Envoi de la recherche à l’API…';
      _startedAt = DateTime.now();
    });

    _progressTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted || _startedAt == null) return;
      final elapsed = DateTime.now().difference(_startedAt!);
      setState(() {
        _elapsed = elapsed;
      });
    });

    try {
      var search = await _scraperApi.startSearch(widget.query);
      if (!mounted) return;
      setState(() {
        _estimatedDuration = search.estimatedDuration;
      });

      _applySearchStatus(search);
      while (search.isInProgress) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        if (!mounted) return;
        search = await _scraperApi.getSearchStatus(search.searchId);
        if (mounted) _applySearchStatus(search);
      }

      if (search.status == 'failed') {
        throw PlantScraperApiException(
          search.error ?? 'La recherche a échoué côté API.',
        );
      }
      if (search.status != 'completed' || search.results == null) {
        throw const FormatException(
          'L’API a terminé sans renvoyer le résultat de la recherche.',
        );
      }
      if (!mounted) return;
      setState(() {
        _searchId = search.searchId;
        _results = search.results;
        _elapsed = DateTime.now().difference(_startedAt!);
        _progress = 1;
      });
    } on PlantScraperApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
      });
    } finally {
      _progressTimer?.cancel();
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _applySearchStatus(PlantScraperSearchStatus search) {
    if (!mounted) return;

    setState(() {
      if (search.status == 'queued') {
        _statusMessage = 'Demande reçue par l’API, démarrage en cours…';
        _progress = null;
      } else if (search.status == 'completed') {
        _statusMessage = 'Recherche terminée.';
        _progress = 1;
      } else if (search.status == 'failed') {
        _statusMessage = 'L’API a signalé un échec.';
        _progress = null;
      } else {
        switch (search.phase) {
          case 'catalogue':
            _statusMessage = 'Recherche lancée : interrogation du catalogue…';
            _progress = null;
          case 'plant':
            _statusMessage =
                'Récupération de la fiche ${search.completed + 1} '
                'sur ${search.total}…';
            _progress = search.total == 0
                ? null
                : 0.1 + 0.8 * search.completed / search.total;
          case 'scraping':
            _statusMessage =
                'Fiches traitées : ${search.completed} sur ${search.total}.';
            _progress = search.total == 0
                ? null
                : 0.1 + 0.8 * search.completed / search.total;
          default:
            _statusMessage = 'Recherche lancée par l’API…';
            _progress = null;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_results != null && _searchId != null) {
      return OnlinePlantSearchResults(
        candidates: _results!,
        searchId: _searchId!,
        scraperApi: _scraperApi,
        onPlantSaved: widget.onPlantSaved,
      );
    }

    final colors = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isLoading) ...[
              Image.asset(
                'assets/gardening.gif',
                width: 150,
                height: 150,
                fit: BoxFit.contain,
                gaplessPlayback: true,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 220,
                child: LinearProgressIndicator(value: _progress),
              ),
              const SizedBox(height: 16),
              Text(
                _statusMessage,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Écoulé : ${_elapsed.inSeconds} s / estimation '
                '${_estimatedDuration.inSeconds} s. Les fiches détaillées '
                'seront chargées à votre demande.',
                textAlign: TextAlign.center,
              ),
            ] else ...[
              Icon(
                Icons.travel_explore,
                size: 48,
                color: colors.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Aucune plante correspondante dans la liste enregistrée.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.error),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _startOnlineSearch,
                icon: const Icon(Icons.search),
                label: Text(
                  _error == null
                      ? 'Lancer une recherche en ligne'
                      : 'Réessayer la recherche en ligne',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
