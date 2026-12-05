import 'dart:async';

import 'package:animations/animations.dart';
import 'package:app_jar/database_helper.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plantpage.dart';
import 'package:app_jar/plant_scraper_api.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart' show DatabaseException;
// /!\ unsupported by web app

class PlantListPage extends StatefulWidget {
  const PlantListPage({
    super.key,
    required this.plantList,
    this.onPlantSaved,
    this.showBackButton = true,
  });

  final List<Plant> plantList;
  final ValueChanged<Plant>? onPlantSaved;
  final bool showBackButton;

  @override
  State<PlantListPage> createState() => _PlantListPageState();
}

class _PlantListPageState extends State<PlantListPage> {
  late List<Plant> _plantList;
  _PlantFilters _filters = const _PlantFilters();

  @override
  void initState() {
    super.initState();
    _plantList = List<Plant>.of(widget.plantList);
  }

  @override
  void didUpdateWidget(covariant PlantListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plantList != widget.plantList) {
      _plantList = List<Plant>.of(widget.plantList);
    }
  }

  void _handlePlantSaved(Plant plant) {
    widget.onPlantSaved?.call(plant);
    if (!_plantList.any((existing) => existing.sourceUrl == plant.sourceUrl)) {
      _plantList.add(plant);
    }
    setState(() {});
  }

  // STRUCTURE DE LA PAGE // 
  
  @override
  Widget build(BuildContext context) {
    final visiblePlants = _filteredPlantList;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 120,
            pinned: true,
            leading: widget.showBackButton ? const BackButton() : null,
            flexibleSpace: const FlexibleSpaceBar(
              title: Text('Plantes'),
              titlePadding: null,
            ),
            actions: [
              IconButton(
                tooltip: 'Rechercher',
                icon: const Icon(Icons.search),
                onPressed: () {
                  showSearch<void>(
                    context: context,
                    delegate: _PlantSearchDelegate(
                      plantList: _plantList,
                      onPlantSaved: _handlePlantSaved,
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Filtres',
                icon: const Icon(Icons.filter_list),
                onPressed: _showFilterSheet,
              ),
            ],
          ),
          _PlantListSliver(
            plantList: visiblePlants,
            emptyMessage: _plantList.isEmpty
                ? 'Aucune plante dans la collection.'
                : 'Aucune plante ne correspond aux filtres.',
          ),
        ],
      ),
    );
  }


  // COMPOSANTS DE FILTRAGE //
  
  List<Plant> get _filteredPlantList {
    final filteredPlants = _plantList.where((plant) {
      return _matchesSelectedExposure(plant.exposure) &&
          _matchesSelectedValue(_filters.foliage, plant.persistence) &&
          _matchesSelectedHeight(plant) &&
          _matchesSelectedFloweringPeriod(plant.floweringPeriod) &&
          _matchesMinimumHardiness(plant.hardiness);
    }).toList();

    filteredPlants.sort(_comparePlants);
    return filteredPlants;
  }

  int _comparePlants(Plant first, Plant second) {
    switch (_filters.sortOrder) {
      case _PlantSortOrder.nameAscending:
        return _compareNames(first, second);
      case _PlantSortOrder.nameDescending:
        return -_compareNames(first, second);
      case _PlantSortOrder.heightAscending:
        return _compareMeasurements(
          _heightMeasurement(first)?.representativeMeters,
          _heightMeasurement(second)?.representativeMeters,
          first,
          second,
        );
      case _PlantSortOrder.heightDescending:
        return _compareMeasurements(
          _heightMeasurement(first)?.representativeMeters,
          _heightMeasurement(second)?.representativeMeters,
          first,
          second,
          descending: true,
        );
      case _PlantSortOrder.floweringAscending:
        return _compareMeasurements(
          _earliestFloweringMonth(first)?.toDouble(),
          _earliestFloweringMonth(second)?.toDouble(),
          first,
          second,
        );
    }
  }

  int _compareNames(Plant first, Plant second) {
    return first.name.toLowerCase().compareTo(second.name.toLowerCase());
  }

  int _compareMeasurements(
    double? firstValue,
    double? secondValue,
    Plant firstPlant,
    Plant secondPlant, {
    bool descending = false,
  }) {
    if (firstValue == null && secondValue == null) {
      return _compareNames(firstPlant, secondPlant);
    }
    if (firstValue == null) return 1;
    if (secondValue == null) return -1;
    final naturalComparison = firstValue.compareTo(secondValue);
    final comparison = descending ? -naturalComparison : naturalComparison;
    return comparison == 0
        ? _compareNames(firstPlant, secondPlant)
        : comparison;
  }

  bool _matchesSelectedExposure(String? exposure) {
    if (_filters.exposure.isEmpty) return true;
    final plantExposures = (exposure ?? '')
        .split(',')
        .map((value) => value.trim().toLowerCase())
        .where((value) => value.isNotEmpty)
        .toSet();
    return _filters.exposure.any(
      (selected) => plantExposures.contains(selected.toLowerCase()),
    );
  }

  bool _matchesSelectedValue(Set<String> selectedValues, String? value) {
    if (selectedValues.isEmpty) return true;
    final normalizedValue = value?.trim().toLowerCase();
    return normalizedValue != null &&
        selectedValues
            .any((selected) => selected.toLowerCase() == normalizedValue);
  }

  bool _matchesSelectedHeight(Plant plant) {
    if (_filters.heightBands.isEmpty) return true;
    final measurement = _heightMeasurement(plant);
    if (measurement == null) return false;
    return _filters.heightBands.any(
      (band) => _heightBandMatches(band, measurement),
    );
  }

  bool _matchesSelectedFloweringPeriod(String? floweringPeriod) {
    if (_filters.floweringMonths.isEmpty && _filters.floweringSeasons.isEmpty) {
      return true;
    }
    final plantMonths = _monthsInFloweringPeriod(floweringPeriod);
    final selectedMonths = <int>{..._filters.floweringMonths};
    for (final season in _filters.floweringSeasons) {
      selectedMonths.addAll(_monthsBySeason[season]!);
    }
    return plantMonths.any(selectedMonths.contains);
  }

  bool _matchesMinimumHardiness(String? hardiness) {
    final threshold = _filters.minimumTemperature;
    if (threshold == null) return true;
    final supportedTemperature = _minimumHardinessTemperature(hardiness);
    return supportedTemperature != null && supportedTemperature <= threshold;
  }

  List<String> get _availableExposures {
    return _distinctOptions(
      _plantList.expand((plant) => (plant.exposure ?? '').split(',')),
    );
  }

  List<String> get _availableFoliage {
    return _distinctOptions(_plantList.map((plant) => plant.persistence ?? ''));
  }

  List<double> get _availableHardinessTemperatures {
    final temperatures = _plantList
        .map((plant) => _minimumHardinessTemperature(plant.hardiness))
        .whereType<double>()
        .toSet()
        .toList();
    temperatures.sort((first, second) => second.compareTo(first));
    return temperatures;
  }

  Future<void> _showFilterSheet() async {
    final selectedFilters = await showModalBottomSheet<_PlantFilters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => _PlantFilterSheet(
        initialFilters: _filters,
        exposures: _availableExposures,
        foliage: _availableFoliage,
        hardinessTemperatures: _availableHardinessTemperatures,
      ),
    );
    if (!mounted || selectedFilters == null) return;
    setState(() => _filters = selectedFilters);
  }
}

class _PlantSearchDelegate extends SearchDelegate<void> {
  _PlantSearchDelegate({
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
  List<Plant>? _results;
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
        await Future<void>.delayed(const Duration(milliseconds: 750));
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
    if (_results != null) {
      return _SavedPlantList(
        plantList: _results!,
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
                '${_estimatedDuration.inSeconds} s, hors temps réseau.',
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

class _SavedPlantList extends StatefulWidget {
  const _SavedPlantList({
    required this.plantList,
    this.onPlantSaved,
  });

  final List<Plant> plantList;
  final ValueChanged<Plant>? onPlantSaved;

  @override
  State<_SavedPlantList> createState() => _SavedPlantListState();
}

class _SavedPlantListState extends State<_SavedPlantList> {
  final Set<String> _savedUrls = {};
  final Set<String> _savingUrls = {};

  Future<void> _savePlant(Plant plant) async {
    final url = plant.sourceUrl;
    if (url == null || url.isEmpty || _savingUrls.contains(url)) return;

    setState(() {
      _savingUrls.add(url);
    });

    late final bool wasInserted;
    try {
      wasInserted = await DatabaseHelper().savePlant(plant);
    } on DatabaseException catch (error) {
      if (!mounted) return;
      setState(() {
        _savingUrls.remove(url);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible d’enregistrer la plante : $error')),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _savingUrls.remove(url);
      _savedUrls.add(url);
    });
    if (wasInserted) {
      widget.onPlantSaved?.call(plant);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wasInserted
              ? '${plant.name} ajoutée au catalogue.'
              : '${plant.name} est déjà dans le catalogue.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _PlantListView(
      plantList: widget.plantList,
      emptyMessage: 'Aucun résultat trouvé.',
      trailingBuilder: (context, plant) {
        final url = plant.sourceUrl;
        final isSaved = url != null && _savedUrls.contains(url);
        final isSaving = url != null && _savingUrls.contains(url);
        final sizeAsText = plant.sizeLabel;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (sizeAsText != null) Text(sizeAsText),
            IconButton(
              tooltip: isSaved ? 'Déjà enregistrée' : 'Enregistrer la plante',
              onPressed: url == null || url.isEmpty || isSaved || isSaving
                  ? null
                  : () => _savePlant(plant),
              icon: isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      isSaved
                          ? Icons.bookmark_added
                          : Icons.bookmark_add_outlined,
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _PlantListView extends StatelessWidget {
  const _PlantListView({
    required this.plantList,
    required this.emptyMessage,
    this.trailingBuilder,
  });

  final List<Plant> plantList;
  final String emptyMessage;
  final Widget Function(BuildContext, Plant)? trailingBuilder;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        _PlantListSliver(
          plantList: plantList,
          emptyMessage: emptyMessage,
          trailingBuilder: trailingBuilder,
        ),
      ],
    );
  }
}

class _PlantListSliver extends StatelessWidget {
  const _PlantListSliver({
    required this.plantList,
    required this.emptyMessage,
    this.trailingBuilder,
  });

  final List<Plant> plantList;
  final String emptyMessage;
  final Widget Function(BuildContext, Plant)? trailingBuilder;

  @override
  Widget build(BuildContext context) {
    if (plantList.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: Text(emptyMessage)),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          if (index.isOdd) {
            return const Divider(height: 1);
          }

          final plantIndex = index ~/ 2;
          final plant = plantList[plantIndex];
          final sizeAsText = plant.sizeLabel ?? '';
          return _OpenContainerWrapper(
            plantList: plantList,
            index: plantIndex,
            closedChild: ListTile(
              title: Text(plant.name),
              subtitle: Text(plant.scientificName ?? ''),
              trailing:
                  trailingBuilder?.call(context, plant) ?? Text(sizeAsText),
            ),
          );
        },
        childCount: plantList.length * 2 - 1,
        semanticIndexCallback: (widget, index) =>
            index.isEven ? index ~/ 2 : null,
      ),
    );
  }
}

List<String> _distinctOptions(Iterable<String> values) {
  final optionsByNormalizedValue = <String, String>{};
  for (final value in values) {
    final trimmedValue = value.trim();
    if (trimmedValue.isNotEmpty) {
      optionsByNormalizedValue.putIfAbsent(
        trimmedValue.toLowerCase(),
        () => trimmedValue,
      );
    }
  }
  final options = optionsByNormalizedValue.values.toList();
  options.sort((first, second) => first.toLowerCase().compareTo(
        second.toLowerCase(),
      ));
  return options;
}

enum _PlantSortOrder {
  nameAscending,
  nameDescending,
  heightAscending,
  heightDescending,
  floweringAscending,
}

enum _PlantHeightBand {
  under50Cm,
  from50CmToUnder1M,
  from1MTo3M,
  over3M,
}

enum _PlantSeason { winter, spring, summer, autumn }

const _plantHeightBands = [
  _PlantHeightBand.under50Cm,
  _PlantHeightBand.from50CmToUnder1M,
  _PlantHeightBand.from1MTo3M,
  _PlantHeightBand.over3M,
];

const _plantMonthNames = [
  'Janvier',
  'Février',
  'Mars',
  'Avril',
  'Mai',
  'Juin',
  'Juillet',
  'Août',
  'Septembre',
  'Octobre',
  'Novembre',
  'Décembre',
];

const _plantMonthShortNames = [
  'Jan',
  'Fév',
  'Mar',
  'Avr',
  'Mai',
  'Juin',
  'Juil',
  'Août',
  'Sep',
  'Oct',
  'Nov',
  'Déc',
];

RangeValues _rangeFromSelectedMonths(Set<int> months) {
  if (months.isEmpty) return const RangeValues(1, 12);
  final sortedMonths = months.toList()..sort();
  return RangeValues(
    sortedMonths.first.toDouble(),
    sortedMonths.last.toDouble(),
  );
}

const _plantSeasons = [
  _PlantSeason.winter,
  _PlantSeason.spring,
  _PlantSeason.summer,
  _PlantSeason.autumn,
];

const _seasonLabels = {
  _PlantSeason.winter: 'Hiver',
  _PlantSeason.spring: 'Printemps',
  _PlantSeason.summer: 'Été',
  _PlantSeason.autumn: 'Automne',
};

const _monthsBySeason = {
  _PlantSeason.winter: {12, 1, 2},
  _PlantSeason.spring: {3, 4, 5},
  _PlantSeason.summer: {6, 7, 8},
  _PlantSeason.autumn: {9, 10, 11},
};

const _monthNumbers = {
  'janvier': 1,
  'fevrier': 2,
  'mars': 3,
  'avril': 4,
  'mai': 5,
  'juin': 6,
  'juillet': 7,
  'aout': 8,
  'septembre': 9,
  'octobre': 10,
  'novembre': 11,
  'decembre': 12,
};

const _seasonWords = {
  _PlantSeason.winter: 'hiver',
  _PlantSeason.spring: 'printemps',
  _PlantSeason.summer: 'ete',
  _PlantSeason.autumn: 'automne',
};

final _monthPattern = RegExp(
  r'\b(janvier|fevrier|mars|avril|mai|juin|juillet|aout|septembre|octobre|novembre|decembre)\b',
);

class _PlantHeightMeasurement {
  const _PlantHeightMeasurement({
    required this.minimumMeters,
    required this.maximumMeters,
  });

  final double minimumMeters;
  final double maximumMeters;

  double get representativeMeters => (minimumMeters + maximumMeters) / 2;
}

String _heightBandLabel(_PlantHeightBand band) {
  switch (band) {
    case _PlantHeightBand.under50Cm:
      return 'Moins de 50 cm';
    case _PlantHeightBand.from50CmToUnder1M:
      return '50 cm à moins de 1 m';
    case _PlantHeightBand.from1MTo3M:
      return '1 à 3 m';
    case _PlantHeightBand.over3M:
      return 'Plus de 3 m';
  }
}

_PlantHeightMeasurement? _heightMeasurement(Plant plant) {
  final description = plant.heightDescription?.trim();
  if (description != null && description.isNotEmpty) {
    final matches = RegExp(
      r'(\d+(?:[,.]\d+)?)\s*(cm|m)?\b',
      caseSensitive: false,
    ).allMatches(description).toList();
    if (matches.isNotEmpty) {
      String? defaultUnit;
      for (final match in matches) {
        final unit = match.group(2);
        if (unit != null) {
          defaultUnit = unit.toLowerCase();
          break;
        }
      }

      final values = <double>[];
      for (final match in matches) {
        final value = double.tryParse(match.group(1)!.replaceAll(',', '.'));
        if (value == null) continue;
        final unit = (match.group(2) ?? defaultUnit ?? 'm').toLowerCase();
        values.add(unit == 'cm' ? value / 100 : value);
      }
      if (values.isNotEmpty) {
        return _PlantHeightMeasurement(
          minimumMeters:
              values.reduce((first, second) => first < second ? first : second),
          maximumMeters:
              values.reduce((first, second) => first > second ? first : second),
        );
      }
    }
  }

  final size = plant.size;
  if (size == null) return null;
  return _PlantHeightMeasurement(
    minimumMeters: size,
    maximumMeters: size,
  );
}

bool _heightBandMatches(
  _PlantHeightBand band,
  _PlantHeightMeasurement measurement,
) {
  switch (band) {
    case _PlantHeightBand.under50Cm:
      return measurement.minimumMeters < 0.5;
    case _PlantHeightBand.from50CmToUnder1M:
      return measurement.maximumMeters >= 0.5 && measurement.minimumMeters < 1;
    case _PlantHeightBand.from1MTo3M:
      return measurement.maximumMeters >= 1 && measurement.minimumMeters <= 3;
    case _PlantHeightBand.over3M:
      return measurement.maximumMeters > 3;
  }
}

String _normalizeFrenchText(String text) {
  return text
      .toLowerCase()
      .replaceAll(RegExp('[àáâä]'), 'a')
      .replaceAll(RegExp('[èéêë]'), 'e')
      .replaceAll(RegExp('[ìíîï]'), 'i')
      .replaceAll(RegExp('[òóôö]'), 'o')
      .replaceAll(RegExp('[ùúûü]'), 'u')
      .replaceAll('ç', 'c');
}

Set<int> _monthsInFloweringPeriod(String? floweringPeriod) {
  if (floweringPeriod == null || floweringPeriod.trim().isEmpty) return {};

  final normalized = _normalizeFrenchText(floweringPeriod);
  final months = <int>{};
  final matches = _monthPattern.allMatches(normalized).toList();
  for (var index = 0; index < matches.length; index++) {
    final startMatch = matches[index];
    final startMonth = _monthNumbers[startMatch.group(1)!]!;
    months.add(startMonth);

    if (index + 1 >= matches.length) continue;
    final endMatch = matches[index + 1];
    final separator = normalized.substring(startMatch.end, endMatch.start);
    if (!RegExp(r'\b(?:a|au|jusqua|jusque)\b|[-–—]').hasMatch(separator)) {
      continue;
    }

    final endMonth = _monthNumbers[endMatch.group(1)!]!;
    var month = startMonth;
    for (var step = 0; step < 12 && month != endMonth; step++) {
      month = month % 12 + 1;
      months.add(month);
    }
  }

  for (final season in _plantSeasons) {
    final seasonWord = _seasonWords[season]!;
    if (RegExp('\\b$seasonWord\\b').hasMatch(normalized)) {
      months.addAll(_monthsBySeason[season]!);
    }
  }
  return months;
}

int? _earliestFloweringMonth(Plant plant) {
  final months = _monthsInFloweringPeriod(plant.floweringPeriod);
  if (months.isEmpty) return null;
  return months.reduce((first, second) => first < second ? first : second);
}

double? _minimumHardinessTemperature(String? hardiness) {
  if (hardiness == null) return null;
  final match = RegExp(
    r'(-?\d+(?:[,.]\d+)?)\s*°?\s*C\b',
    caseSensitive: false,
  ).firstMatch(hardiness);
  if (match == null) return null;
  return double.tryParse(match.group(1)!.replaceAll(',', '.'));
}

String _formatTemperature(double temperature) {
  return temperature
      .toStringAsFixed(1)
      .replaceFirst(RegExp(r'\.0$'), '')
      .replaceAll('.', ',');
}

class _PlantFilters {
  const _PlantFilters({
    this.exposure = const {},
    this.foliage = const {},
    this.heightBands = const {},
    this.floweringMonths = const {},
    this.floweringSeasons = const {},
    this.minimumTemperature,
    this.sortOrder = _PlantSortOrder.nameAscending,
  });

  final Set<String> exposure;
  final Set<String> foliage;
  final Set<_PlantHeightBand> heightBands;
  final Set<int> floweringMonths;
  final Set<_PlantSeason> floweringSeasons;
  final double? minimumTemperature;
  final _PlantSortOrder sortOrder;
}

class _PlantFilterSheet extends StatefulWidget {
  const _PlantFilterSheet({
    required this.initialFilters,
    required this.exposures,
    required this.foliage,
    required this.hardinessTemperatures,
  });

  final _PlantFilters initialFilters;
  final List<String> exposures;
  final List<String> foliage;
  final List<double> hardinessTemperatures;

  @override
  State<_PlantFilterSheet> createState() => _PlantFilterSheetState();
}

class _PlantFilterSheetState extends State<_PlantFilterSheet> {
  late final Set<String> _selectedExposure =
      Set<String>.of(widget.initialFilters.exposure);
  late final Set<String> _selectedFoliage =
      Set<String>.of(widget.initialFilters.foliage);
  late final Set<_PlantHeightBand> _selectedHeightBands =
      Set<_PlantHeightBand>.of(widget.initialFilters.heightBands);
  late final Set<_PlantSeason> _selectedFloweringSeasons =
      Set<_PlantSeason>.of(widget.initialFilters.floweringSeasons);
  late RangeValues _floweringMonthRange =
      _rangeFromSelectedMonths(widget.initialFilters.floweringMonths);
  late bool _isFloweringMonthRangeActive =
      widget.initialFilters.floweringMonths.isNotEmpty;
  late double? _minimumTemperature = widget.initialFilters.minimumTemperature;
  late _PlantSortOrder _sortOrder = widget.initialFilters.sortOrder;

  Set<int> get _selectedFloweringMonths {
    if (!_isFloweringMonthRangeActive) return {};
    return {
      for (var month = _floweringMonthRange.start.round();
          month <= _floweringMonthRange.end.round();
          month++)
        month,
    };
  }

  void _reset() {
    setState(() {
      _selectedExposure.clear();
      _selectedFoliage.clear();
      _selectedHeightBands.clear();
      _selectedFloweringSeasons.clear();
      _floweringMonthRange = const RangeValues(1, 12);
      _isFloweringMonthRangeActive = false;
      _minimumTemperature = null;
      _sortOrder = _PlantSortOrder.nameAscending;
    });
  }

  void _apply() {
    Navigator.of(context).pop(
      _PlantFilters(
        exposure: Set<String>.unmodifiable(_selectedExposure),
        foliage: Set<String>.unmodifiable(_selectedFoliage),
        heightBands: Set<_PlantHeightBand>.unmodifiable(_selectedHeightBands),
        floweringMonths: Set<int>.unmodifiable(_selectedFloweringMonths),
        floweringSeasons:
            Set<_PlantSeason>.unmodifiable(_selectedFloweringSeasons),
        minimumTemperature: _minimumTemperature,
        sortOrder: _sortOrder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.78,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Filtres et tri',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: _reset,
                    child: const Text('Réinitialiser'),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  children: [
                    _buildChoiceSection<String>(
                      title: 'Exposition',
                      sectionKey: 'exposure',
                      options: widget.exposures,
                      selection: _selectedExposure,
                      initiallyExpanded: true,
                    ),
                    _buildChoiceSection<String>(
                      title: 'Feuillage',
                      sectionKey: 'foliage',
                      options: widget.foliage,
                      selection: _selectedFoliage,
                      initiallyExpanded: true,
                    ),
                    _buildChoiceSection<_PlantHeightBand>(
                      title: 'Hauteur',
                      sectionKey: 'height',
                      options: _plantHeightBands,
                      selection: _selectedHeightBands,
                      labelBuilder: _heightBandLabel,
                    ),
                    _buildFloweringSection(),
                    _buildDropdownSection(
                      title: 'Rusticité',
                      sectionKey: 'hardiness',
                      initiallyExpanded: false,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Température minimale supportée',
                          border: OutlineInputBorder(),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            key: const ValueKey('hardiness-threshold'),
                            isExpanded: true,
                            value: _minimumTemperature?.toString() ?? 'all',
                            items: [
                              const DropdownMenuItem(
                                value: 'all',
                                child: Text('Toutes'),
                              ),
                              ...widget.hardinessTemperatures.map(
                                (temperature) => DropdownMenuItem(
                                  value: temperature.toString(),
                                  child: Text(
                                    'Jusqu’à ${_formatTemperature(temperature)} °C ou plus froid',
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (value) {
                              setState(() {
                                _minimumTemperature =
                                    value == null || value == 'all'
                                        ? null
                                        : double.parse(value);
                              });
                            },
                          ),
                        ),
                      ),
                    ),
                    _buildDropdownSection(
                      title: 'Trier par',
                      sectionKey: 'sort',
                      initiallyExpanded: false,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Trier par',
                          border: OutlineInputBorder(),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<_PlantSortOrder>(
                            key: const ValueKey('plant-sort-order'),
                            isExpanded: true,
                            value: _sortOrder,
                            items: const [
                              DropdownMenuItem(
                                value: _PlantSortOrder.nameAscending,
                                child: Text('Nom A–Z'),
                              ),
                              DropdownMenuItem(
                                value: _PlantSortOrder.nameDescending,
                                child: Text('Nom Z–A'),
                              ),
                              DropdownMenuItem(
                                value: _PlantSortOrder.heightAscending,
                                child: Text('Hauteur croissante'),
                              ),
                              DropdownMenuItem(
                                value: _PlantSortOrder.heightDescending,
                                child: Text('Hauteur décroissante'),
                              ),
                              DropdownMenuItem(
                                value: _PlantSortOrder.floweringAscending,
                                child: Text('Floraison la plus précoce'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _sortOrder = value);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _apply,
                  child: const Text('Appliquer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChoiceSection<T extends Object>({
    required String title,
    required String sectionKey,
    required List<T> options,
    required Set<T> selection,
    String Function(T value)? labelBuilder,
    bool initiallyExpanded = false,
  }) {
    if (options.isEmpty) return const SizedBox.shrink();

    return ExpansionTile(
      key: ValueKey('$sectionKey-section'),
      initiallyExpanded: initiallyExpanded,
      title: Text(title),
      children: [
        Wrap(
          children: options.map((option) {
            return FilterChip(
              key: ValueKey('$sectionKey-${option.toString()}'),
              label: Text(labelBuilder?.call(option) ?? option.toString()),
              selected: selection.contains(option),
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    selection.add(option);
                  } else {
                    selection.remove(option);
                  }
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildFloweringSection() {
    return ExpansionTile(
      key: const ValueKey('flowering-section'),
      initiallyExpanded: true,
      title: const Text('Floraison'),
      children: [
        Wrap(
          children: _plantSeasons.map((season) {
            return FilterChip(
              key: ValueKey('flowering-season-${season.name}'),
              label: Text(_seasonLabels[season]!),
              selected: _selectedFloweringSeasons.contains(season),
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _selectedFloweringSeasons.add(season);
                  } else {
                    _selectedFloweringSeasons.remove(season);
                  }
                });
              },
            );
          }).toList(),
        ),
        ExpansionTile(
          key: const ValueKey('flowering-month-section'),
          title: const Text('Filtrer par mois'),
          subtitle: Text(_floweringMonthRangeLabel),
          children: [
            Row(
              children: [
                Text(_plantMonthShortNames.first),
                const Spacer(),
                Text(_plantMonthShortNames.last),
              ],
            ),
            RangeSlider(
              key: const ValueKey('flowering-month-range'),
              values: _floweringMonthRange,
              min: 1,
              max: 12,
              divisions: 11,
              labels: RangeLabels(
                _plantMonthNames[_floweringMonthRange.start.round() - 1],
                _plantMonthNames[_floweringMonthRange.end.round() - 1],
              ),
              onChanged: (range) {
                setState(() {
                  _floweringMonthRange = range;
                  _isFloweringMonthRangeActive =
                      range.start.round() > 1 || range.end.round() < 12;
                });
              },
            ),
          ],
        ),
      ],
    );
  }

  String get _floweringMonthRangeLabel {
    if (!_isFloweringMonthRangeActive) return 'Toute l’année';
    final start = _plantMonthNames[_floweringMonthRange.start.round() - 1];
    final end = _plantMonthNames[_floweringMonthRange.end.round() - 1];
    return start == end ? start : '$start – $end';
  }

  Widget _buildDropdownSection({
    required String title,
    required String sectionKey,
    required Widget child,
    required bool initiallyExpanded,
  }) {
    return ExpansionTile(
      key: ValueKey('$sectionKey-section'),
      initiallyExpanded: initiallyExpanded,
      title: Text(title),
      children: [child],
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
    return OpenContainer(
      openBuilder: (context, closedContainer) {
        return MyPlantPage(plantList: plantList, index: index);
      },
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
