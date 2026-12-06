import 'dart:async';

import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_scraper_api.dart';
import 'package:app_jar/plant_search_results.dart';
import 'package:flutter/material.dart';

class PlantOnlineSearchSection extends StatelessWidget {
  const PlantOnlineSearchSection({
    required this.query,
    this.onPlantSaved,
    this.scraperApi,
    super.key,
  });

  final String query;
  final ValueChanged<Plant>? onPlantSaved;
  final PlantScraperApi? scraperApi;

  @override
  Widget build(BuildContext context) {
    final hasQuery = query.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!hasQuery)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Saisissez un nom pour lancer une recherche en ligne.',
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: !hasQuery
                  ? null
                  : () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => PlantOnlineSearchPage(
                            query: query.trim(),
                            onPlantSaved: onPlantSaved,
                            scraperApi: scraperApi,
                          ),
                        ),
                      );
                    },
              icon: const Icon(Icons.search),
              label: const Text('Lancer une recherche en ligne'),
            ),
          ),
        ],
      ),
    );
  }
}

class PlantOnlineSearchPage extends StatefulWidget {
  const PlantOnlineSearchPage({
    required this.query,
    this.onPlantSaved,
    this.scraperApi,
    super.key,
  });

  final String query;
  final ValueChanged<Plant>? onPlantSaved;
  final PlantScraperApi? scraperApi;

  @override
  State<PlantOnlineSearchPage> createState() => _PlantOnlineSearchPageState();
}

class _PlantOnlineSearchPageState extends State<PlantOnlineSearchPage> {
  late final PlantScraperApi _scraperApi;
  late final bool _ownsScraperApi;
  Timer? _progressTimer;
  DateTime? _startedAt;
  Duration _estimatedDuration = const Duration(seconds: 5);
  Duration _elapsed = Duration.zero;
  List<PlantScraperCandidate>? _results;
  String? _searchId;
  String? _error;
  String _statusMessage = 'Envoi de la recherche à l’API…';
  double? _progress;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _ownsScraperApi = widget.scraperApi == null;
    _scraperApi = widget.scraperApi ?? PlantScraperApi();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startOnlineSearch();
    });
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    if (_ownsScraperApi) _scraperApi.close();
    super.dispose();
  }

  Future<void> _startOnlineSearch() async {
    final query = widget.query.trim();
    if (_isLoading || query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
      _results = null;
      _searchId = null;
      _elapsed = Duration.zero;
      _progress = null;
      _statusMessage = 'Envoi de la recherche à l’API…';
      _startedAt = DateTime.now();
    });

    _progressTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _startedAt == null) return;
      setState(() {
        _elapsed = DateTime.now().difference(_startedAt!);
      });
    });

    try {
      var search = await _scraperApi.startSearch(query);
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
        _error = error.message;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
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
    final query = widget.query.trim();
    final hasResults = _results != null && _searchId != null;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Recherche en ligne')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isLoading) ...[
                Image.asset(
                  'assets/gardening.gif',
                  width: 96,
                  height: 96,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: _progress),
                const SizedBox(height: 8),
                Text(_statusMessage, textAlign: TextAlign.center),
                Text(
                  'Écoulé : ${_elapsed.inSeconds} s / estimation '
                  '${_estimatedDuration.inSeconds} s.',
                  textAlign: TextAlign.center,
                ),
              ],
              if (_error != null) ...[
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.error),
                ),
                const SizedBox(height: 8),
              ],
              if (hasResults)
                OnlinePlantSearchResults(
                  candidates: _results!,
                  searchId: _searchId!,
                  scraperApi: _scraperApi,
                  onPlantSaved: widget.onPlantSaved,
                  embedded: true,
                ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isLoading || query.isEmpty
                      ? null
                      : _startOnlineSearch,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                  label: Text(
                    _isLoading
                        ? 'Recherche en ligne…'
                        : _error != null
                        ? 'Réessayer la recherche en ligne'
                        : hasResults
                        ? 'Nouvelle recherche en ligne'
                        : 'Lancer une recherche en ligne',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
