import 'dart:async';

import 'package:animations/animations.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plantpage.dart';
import 'package:app_jar/plant_scraper_api.dart';
import 'package:flutter/material.dart';
// /!\ unsupported by web app

class PlantListPage extends StatelessWidget {
  const PlantListPage({super.key, required this.plantList});
  final List<Plant> plantList;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Plantes'),
        actions: [
          IconButton(
            tooltip: 'Rechercher',
            icon: const Icon(Icons.search),
            onPressed: () {
              showSearch<void>(
                context: context,
                delegate: _PlantSearchDelegate(plantList: plantList),
              );
            },
          ),
          IconButton(
            tooltip: 'Filtres',
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showPlantFilterSheet(context),
          ),
        ],
      ),
      body: _PlantListView(
        plantList: plantList,
        emptyMessage: 'Aucune plante dans la collection.',
      ),
    );
  }
}

class _PlantSearchDelegate extends SearchDelegate<void> {
  _PlantSearchDelegate({required this.plantList});

  final List<Plant> plantList;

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
      return _PlantListView(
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
      return _PlantListView(
        plantList: localResults,
        emptyMessage: 'Aucune plante locale correspondante.',
      );
    }

    return _OnlineSearchPrompt(
      key: ValueKey(searchText),
      query: searchText,
    );
  }
}

class _OnlineSearchPrompt extends StatefulWidget {
  const _OnlineSearchPrompt({super.key, required this.query});

  final String query;

  @override
  State<_OnlineSearchPrompt> createState() => _OnlineSearchPromptState();
}

class _OnlineSearchPromptState extends State<_OnlineSearchPrompt> {
  static const _fallbackEstimate = Duration(seconds: 8);

  late final PlantScraperApi _scraperApi;
  Timer? _progressTimer;
  DateTime? _startedAt;
  Duration _estimatedDuration = _fallbackEstimate;
  Duration _elapsed = Duration.zero;
  List<Plant>? _results;
  String? _error;
  double _progress = 0;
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
      _progress = 0;
      _startedAt = DateTime.now();
    });

    _progressTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted || _startedAt == null) return;
      final elapsed = DateTime.now().difference(_startedAt!);
      final estimatedProgress =
          elapsed.inMilliseconds / _estimatedDuration.inMilliseconds;
      setState(() {
        _elapsed = elapsed;
        _progress = estimatedProgress.clamp(0.0, 0.95).toDouble();
      });
    });

    try {
      final estimate = await _scraperApi.estimateSearchDuration();
      if (!mounted) return;
      setState(() {
        _estimatedDuration = estimate;
      });

      final results = await _scraperApi.search(widget.query);
      if (!mounted) return;
      setState(() {
        _results = results;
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

  @override
  Widget build(BuildContext context) {
    if (_results != null) {
      return _PlantListView(
        plantList: _results!,
        emptyMessage: 'Aucun résultat trouvé.',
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
                'Recherche en ligne...',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Écoulé : ${_elapsed.inSeconds} s / environ '
                '${_estimatedDuration.inSeconds} s (hors réseau)',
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

class _PlantListView extends StatelessWidget {
  const _PlantListView({
    required this.plantList,
    required this.emptyMessage,
  });

  final List<Plant> plantList;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (plantList.isEmpty) {
      return Center(child: Text(emptyMessage));
    }

    return ListView.separated(
      itemCount: plantList.length,
      itemBuilder: (context, index) {
        final plant = plantList[index];
        final sizeAsText = plant.size == null ? '' : '${plant.size} m';
        return _OpenContainerWrapper(
          plantList: plantList,
          index: index,
          closedChild: ListTile(
            title: Text(plant.name),
            subtitle: Text(plant.scientificName ?? ''),
            trailing: Text(sizeAsText),
          ),
        );
      },
      separatorBuilder: (context, index) => const Divider(height: 1),
    );
  }
}

void _showPlantFilterSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    builder: (context) => const _PlantFilterSheet(),
  );
}

class _PlantFilterSheet extends StatelessWidget {
  const _PlantFilterSheet();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 240,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Text(
          'Filtres',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
    );
  }
}

class _OpenContainerWrapper extends StatelessWidget {
  const _OpenContainerWrapper(
      {required this.plantList,
      required this.index,
      required this.closedChild});
  final List<Plant> plantList;
  final int index;
  final Widget closedChild;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OpenContainer(
      openBuilder: (context, closedContainer) {
        return MyPlantPage(plantList: plantList, index: index);
      },
      openColor: theme.cardColor,
      closedShape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(0)),
      ),
      closedElevation: 0,
      closedColor: theme.cardColor,
      closedBuilder: (context, openContainer) {
        return InkWell(
          onTap: () {
            openContainer();
          },
          child: closedChild,
        );
      },
    );
  }
}
