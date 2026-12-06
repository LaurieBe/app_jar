import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_list_view.dart';
import 'package:app_jar/plant_search.dart';
import 'package:app_jar/plant_scraper_api.dart';
import 'package:app_jar/widgets/app_filter_chip.dart';
import 'package:app_jar/widgets/app_expansion_tile.dart';
import 'package:app_jar/widgets/split_button.dart';
import 'package:flutter/material.dart';
// /!\ unsupported by web app

class PlantListPage extends StatefulWidget {
  const PlantListPage({
    super.key,
    required this.plantList,
    this.onPlantSaved,
    this.scraperApi,
    this.showBackButton = true,
  });

  final List<Plant> plantList;
  final ValueChanged<Plant>? onPlantSaved;
  final PlantScraperApi? scraperApi;
  final bool showBackButton;

  @override
  State<PlantListPage> createState() => _PlantListPageState();
}

class _PlantListPageState extends State<PlantListPage> {

  // COMPOSANTS DE LA PAGE //

  late List<Plant> _plantList;
  _PlantFilters _filters = const _PlantFilters();
  final TextEditingController _searchController = TextEditingController();
  late final FocusNode _searchFocusNode;
  String _searchQuery = '';
  bool _collapseAppBarForSearch = false;

  @override
  void initState() {
    super.initState();
    _plantList = List<Plant>.of(widget.plantList);
    _searchFocusNode = FocusNode()..addListener(_handleSearchFocusChanged);
  }

  @override
  void didUpdateWidget(covariant PlantListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plantList != widget.plantList) {
      _plantList = List<Plant>.of(widget.plantList);
    }
  }

  @override
  void dispose() {
    _searchFocusNode
      ..removeListener(_handleSearchFocusChanged)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleSearchFocusChanged() {
    if (_searchFocusNode.hasFocus && !_collapseAppBarForSearch) {
      setState(() {
        _collapseAppBarForSearch = true;
      });
    }
  }

  void _handlePlantSaved(Plant plant) {
    widget.onPlantSaved?.call(plant);
    if (!_plantList.any((existing) => existing.sourceUrl == plant.sourceUrl)) {
      _plantList.add(plant);
    }
    setState(() {});
  }

  void _handleSearchChanged(String query) {
    setState(() => _searchQuery = query);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  int get _activeFilterCount {
    return [
      _filters.exposure.isNotEmpty,
      _filters.foliage.isNotEmpty,
      _filters.heightBands.isNotEmpty,
      _filters.floweringMonths.isNotEmpty ||
          _filters.floweringSeasons.isNotEmpty,
      _filters.minimumTemperature != null,
    ].where((isActive) => isActive).length;
  }

  void _toggleExposure(String? exposure) {
    final selectedExposures = Set<String>.of(_filters.exposure);
    if (exposure == null) {
      selectedExposures.clear();
    } else if (!selectedExposures.add(exposure)) {
      selectedExposures.remove(exposure);
    }

    setState(() {
      _filters = _copyFilters(exposure: selectedExposures);
    });
  }

  void _resetFilters() {
    setState(() {
      _filters = _PlantFilters(sortOrder: _filters.sortOrder);
    });
  }

  void _changeSortOrder(_PlantSortOrder sortOrder) {
    setState(() {
      _filters = _copyFilters(sortOrder: sortOrder);
    });
  }

  void _toggleSortDirection() {
    final nextSortOrder = switch (_filters.sortOrder) {
      _PlantSortOrder.nameAscending => _PlantSortOrder.nameDescending,
      _PlantSortOrder.nameDescending => _PlantSortOrder.nameAscending,
      _PlantSortOrder.heightAscending => _PlantSortOrder.heightDescending,
      _PlantSortOrder.heightDescending => _PlantSortOrder.heightAscending,
      _PlantSortOrder.floweringAscending => _PlantSortOrder.floweringDescending,
      _PlantSortOrder.floweringDescending => _PlantSortOrder.floweringAscending,
    };
    _changeSortOrder(nextSortOrder);
  }

  _PlantFilters _copyFilters({
    Set<String>? exposure,
    _PlantSortOrder? sortOrder,
  }) {
    return _PlantFilters(
      exposure: exposure ?? _filters.exposure,
      foliage: _filters.foliage,
      heightBands: _filters.heightBands,
      floweringMonths: _filters.floweringMonths,
      floweringSeasons: _filters.floweringSeasons,
      minimumTemperature: _filters.minimumTemperature,
      sortOrder: sortOrder ?? _filters.sortOrder,
    );
  }

  //////////////////////////////////////////////////////////////////
  ////////////////////// STRUCTURE DE LA PAGE //////////////////////
  //////////////////////////////////////////////////////////////////

  @override
  Widget build(BuildContext context) {
    final visiblePlants = _filteredPlantList;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: CustomScrollView(
        slivers: [

          //TITRE//
          SliverAppBar(
            expandedHeight: _collapseAppBarForSearch ? kToolbarHeight : 160,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text('Mes plantes', style: textTheme.headlineMedium),
              titlePadding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 16),
            ),
          ),

          // BARRE DE RECHERCHE ET FILTRAGE //
          SliverPersistentHeader(
            pinned: true,
            delegate: _PinnedHeaderDelegate(
              height: 72,
              child: _PlantSearchAndFilterBar(
                controller: _searchController,
                focusNode: _searchFocusNode,
                query: _searchQuery,
                activeFilterCount: _activeFilterCount,
                onChanged: _handleSearchChanged,
                onClear: _clearSearch,
                onOpenFilters: _showFilterSheet,
              ),
            ),
          ),

          // FILTRES RAPIDES D'EXPOSITION //
          SliverToBoxAdapter(
            child: _QuickExposureFilters(
              exposures: _availableExposures,
              selectedExposures: _filters.exposure,
              plantCount: _plantList.length,
              activeFilterCount: _activeFilterCount,
              onExposureSelected: _toggleExposure,
              onClearFilters: _resetFilters,
            ),
          ),

          // NOMBRE DE PLANTES ET TRI //
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 16, 8),
              child: Row(
                children: [
                  // NOMBRE DE PLANTES //
                  Expanded(
                    child: Text(
                      '${visiblePlants.length} '
                      '${visiblePlants.length == 1 ? 'plante' : 'plantes'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                  ),
                  // TRI //
                  SplitButton<_PlantSortOrder>(
                    label: _shortSortOrderLabel(_filters.sortOrder),
                    icon: Icons.sort,
                    size: SplitButtonSize.small,
                    actionTooltip: 'Inverser le sens du tri',
                    menuTooltip: 'Trier les plantes',
                    onPressed: _toggleSortDirection,
                    selectedValue: _filters.sortOrder,
                    onSelected: _changeSortOrder,
                    items: [
                      for (final sortOrder in _PlantSortOrder.values)
                        PopupMenuItem(
                          value: sortOrder,
                          child: Text(_sortOrderLabel(sortOrder)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // LISTE DES PLANTES //
          if (visiblePlants.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_emptyMessage, textAlign: TextAlign.center),
              ),
            )
          else
            PlantListSliver(
              plantList: visiblePlants,
              emptyMessage: _emptyMessage,
            ),
          SliverToBoxAdapter(
            child: PlantOnlineSearchSection(
              key: ValueKey(_searchQuery.trim()),
              query: _searchQuery.trim(),
              scraperApi: widget.scraperApi,
              onPlantSaved: _handlePlantSaved,
            ),
          ),
        ],
      ),
    );
  }

  String get _emptyMessage {
    if (_plantList.isEmpty) return 'Aucune plante dans la collection.';
    if (_searchQuery.trim().isNotEmpty) {
      return 'Aucune plante ne correspond à la recherche.';
    }
    return 'Aucune plante ne correspond aux filtres.';
  }


  ///////////////////////////////////////////////////////////////////////////
  /////////////////////////// COMPOSANTS DE FILTRAGE ////////////////////////
  ///////////////////////////////////////////////////////////////////////////


  List<Plant> get _filteredPlantList {
    final filteredPlants = _plantList.where((plant) {
      return _matchesSearchQuery(plant) &&
          _matchesSelectedExposure(plant.exposure) &&
          _matchesSelectedValue(_filters.foliage, plant.persistence) &&
          _matchesSelectedHeight(plant) &&
          _matchesSelectedFloweringPeriod(plant.floweringPeriod) &&
          _matchesMinimumHardiness(plant.hardiness);
    }).toList();

    filteredPlants.sort(_comparePlants);
    return filteredPlants;
  }

  bool _matchesSearchQuery(Plant plant) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return true;
    return plant.name.toLowerCase().contains(query) ||
        (plant.scientificName?.toLowerCase().contains(query) ?? false);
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
      case _PlantSortOrder.floweringDescending:
        return _compareMeasurements(
          _latestFloweringMonth(first)?.toDouble(),
          _latestFloweringMonth(second)?.toDouble(),
          first,
          second,
          descending: true,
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
        selectedValues.any(
          (selected) => selected.toLowerCase() == normalizedValue,
        );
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
    _searchFocusNode.unfocus();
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
  options.sort(
    (first, second) => first.toLowerCase().compareTo(second.toLowerCase()),
  );
  return options;
}

enum _PlantSortOrder {
  nameAscending,
  nameDescending,
  heightAscending,
  heightDescending,
  floweringAscending,
  floweringDescending,
}

enum _PlantHeightBand { under50Cm, from50CmToUnder1M, from1MTo3M, over3M }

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
      return '< 50 cm';
    case _PlantHeightBand.from50CmToUnder1M:
      return '50 cm à 1 m';
    case _PlantHeightBand.from1MTo3M:
      return '1 à 3 m';
    case _PlantHeightBand.over3M:
      return '> 3 m';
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
          minimumMeters: values.reduce(
            (first, second) => first < second ? first : second,
          ),
          maximumMeters: values.reduce(
            (first, second) => first > second ? first : second,
          ),
        );
      }
    }
  }

  final size = plant.size;
  if (size == null) return null;
  return _PlantHeightMeasurement(minimumMeters: size, maximumMeters: size);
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

int? _latestFloweringMonth(Plant plant) {
  final months = _monthsInFloweringPeriod(plant.floweringPeriod);
  if (months.isEmpty) return null;
  return months.reduce((first, second) => first > second ? first : second);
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

// FILTRES ET TRI //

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
  late final Set<String> _selectedExposure = Set<String>.of(
    widget.initialFilters.exposure,
  );
  late final Set<String> _selectedFoliage = Set<String>.of(
    widget.initialFilters.foliage,
  );
  late final Set<_PlantHeightBand> _selectedHeightBands =
      Set<_PlantHeightBand>.of(widget.initialFilters.heightBands);
  late final Set<_PlantSeason> _selectedFloweringSeasons = Set<_PlantSeason>.of(
    widget.initialFilters.floweringSeasons,
  );
  late RangeValues _floweringMonthRange = _rangeFromSelectedMonths(
    widget.initialFilters.floweringMonths,
  );
  late bool _isFloweringMonthRangeActive =
      widget.initialFilters.floweringMonths.isNotEmpty;
  late double? _minimumTemperature = widget.initialFilters.minimumTemperature;

  Set<int> get _selectedFloweringMonths {
    if (!_isFloweringMonthRangeActive) return {};
    return {
      for (
        var month = _floweringMonthRange.start.round();
        month <= _floweringMonthRange.end.round();
        month++
      )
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
    });
  }

  void _apply() {
    Navigator.of(context).pop(
      _PlantFilters(
        exposure: Set<String>.unmodifiable(_selectedExposure),
        foliage: Set<String>.unmodifiable(_selectedFoliage),
        heightBands: Set<_PlantHeightBand>.unmodifiable(_selectedHeightBands),
        floweringMonths: Set<int>.unmodifiable(_selectedFloweringMonths),
        floweringSeasons: Set<_PlantSeason>.unmodifiable(
          _selectedFloweringSeasons,
        ),
        minimumTemperature: _minimumTemperature,
        sortOrder: widget.initialFilters.sortOrder,
      ),
    );
  }

  //////////////////////////////////////////////////////////////////
  //////////////////////// ZONE DE FILTRAGE ////////////////////////
  //////////////////////////////////////////////////////////////////

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filterSections = <Widget>[
      if (widget.exposures.isNotEmpty)
        _buildChoiceSection<String>(
          title: 'Exposition',
          sectionKey: 'exposure',
          options: widget.exposures,
          selection: _selectedExposure,
        ),
      if (widget.foliage.isNotEmpty)
        _buildChoiceSection<String>(
          title: 'Feuillage',
          sectionKey: 'foliage',
          options: widget.foliage,
          selection: _selectedFoliage,
        ),
      _buildChoiceSection<_PlantHeightBand>(
        title: 'Hauteur',
        sectionKey: 'height',
        options: _plantHeightBands,
        selection: _selectedHeightBands,
        labelBuilder: _heightBandLabel,
      ),
      _buildFloweringSection(),
      _buildFloweringMonthSection(),
      _buildHardinessSection(),
    ];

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
                    child: Text('Filtres', style: theme.textTheme.titleLarge),
                  ),
                  TextButton(
                    onPressed: _reset,
                    child: const Text('Réinitialiser'),
                  ),
                ],
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: filterSections.length,
                  itemBuilder: (context, index) => filterSections[index],
                  separatorBuilder: (context, index) =>
                      Divider(height: 1, color: theme.dividerColor),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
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
  }) {
    if (options.isEmpty) return const SizedBox.shrink();

    return AppExpansionTile(
      key: ValueKey('$sectionKey-section'),
      title: Text(title),
      children: [
        Wrap(
          children: options.map((option) {
            return AppFilterChip(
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
    return AppExpansionTile(
      key: const ValueKey('flowering-section'),
      title: const Text('Floraison'),
      children: [
        Wrap(
          children: _plantSeasons.map((season) {
            return AppFilterChip(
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
      ],
    );
  }

  Widget _buildFloweringMonthSection() {
    return AppExpansionTile(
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
    );
  }

  Widget _buildHardinessSection() {
    return AppExpansionTile(
      key: const ValueKey('hardiness-section'),
      title: const Text('Rusticité'),
      children: [
        Wrap(
          children: [
            AppFilterChip(
              key: const ValueKey('hardiness-all'),
              label: const Text('Toutes'),
              selected: _minimumTemperature == null,
              onSelected: (selected) {
                if (!selected) return;
                setState(() => _minimumTemperature = null);
              },
            ),
            ...widget.hardinessTemperatures.map((temperature) {
              return AppFilterChip(
                key: ValueKey('hardiness-${temperature.toString()}'),
                label: Text('${_formatTemperature(temperature)}°'),
                selected: _minimumTemperature == temperature,
                onSelected: (selected) {
                  setState(() {
                    _minimumTemperature = selected ? temperature : null;
                  });
                },
              );
            }),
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
}

String _sortOrderLabel(_PlantSortOrder sortOrder) {
  switch (sortOrder) {
    case _PlantSortOrder.nameAscending:
      return 'Nom A–Z';
    case _PlantSortOrder.nameDescending:
      return 'Nom Z–A';
    case _PlantSortOrder.heightAscending:
      return 'Hauteur croissante';
    case _PlantSortOrder.heightDescending:
      return 'Hauteur décroissante';
    case _PlantSortOrder.floweringAscending:
      return 'Floraison la plus précoce';
    case _PlantSortOrder.floweringDescending:
      return 'Floraison la plus tardive';
  }
}

String _shortSortOrderLabel(_PlantSortOrder sortOrder) {
  switch (sortOrder) {
    case _PlantSortOrder.nameAscending:
      return 'Nom A–Z';
    case _PlantSortOrder.nameDescending:
      return 'Nom Z–A';
    case _PlantSortOrder.heightAscending:
      return 'Hauteur ↑';
    case _PlantSortOrder.heightDescending:
      return 'Hauteur ↓';
    case _PlantSortOrder.floweringAscending:
      return 'Floraison ↑';
    case _PlantSortOrder.floweringDescending:
      return 'Floraison ↓';
  }
}

class _PinnedHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _PinnedHeaderDelegate({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _PinnedHeaderDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.child != child;
  }
}

class _PlantSearchAndFilterBar extends StatelessWidget {
  const _PlantSearchAndFilterBar({
    required this.controller,
    required this.focusNode,
    required this.query,
    required this.activeFilterCount,
    required this.onChanged,
    required this.onClear,
    required this.onOpenFilters,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String query;
  final int activeFilterCount;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onOpenFilters;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
        child: Row(
          children: [
            Expanded(
              child: SearchBar(
                controller: controller,
                focusNode: focusNode,
                hintText: 'Rechercher vos plantes',
                leading: const Icon(Icons.search),
                trailing: [
                  if (query.isNotEmpty)
                    IconButton(
                      tooltip: 'Effacer la recherche',
                      icon: const Icon(Icons.clear),
                      onPressed: onClear,
                    ),
                ],
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                backgroundColor: WidgetStatePropertyAll(
                  colors.surfaceContainerLowest,
                ),
                elevation: const WidgetStatePropertyAll(0),
              ),
            ),
            const SizedBox(width: 8),
            Badge(
              isLabelVisible: activeFilterCount > 0,
              backgroundColor: colors.primary,
              label: Text('$activeFilterCount'),
              child: IconButton.filledTonal(
                tooltip: 'Filtres',
                onPressed: onOpenFilters,
                icon: const Icon(Icons.tune),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickExposureFilters extends StatelessWidget {
  const _QuickExposureFilters({
    required this.exposures,
    required this.selectedExposures,
    required this.plantCount,
    required this.activeFilterCount,
    required this.onExposureSelected,
    required this.onClearFilters,
  });

  final List<String> exposures;
  final Set<String> selectedExposures;
  final int plantCount;
  final int activeFilterCount;
  final ValueChanged<String?> onExposureSelected;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        scrollDirection: Axis.horizontal,
        itemCount: exposures.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return AppFilterChip(
              label: Text('Toutes ($plantCount)'),
              selected: activeFilterCount == 0,
              onSelected: (_) => onClearFilters(),
            );
          }

          final exposure = exposures[index - 1];
          return AppFilterChip(
            label: Text(exposure),
            selected: selectedExposures.contains(exposure),
            onSelected: (_) => onExposureSelected(exposure),
          );
        },
      ),
    );
  }
}
