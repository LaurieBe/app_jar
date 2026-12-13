import 'package:app_jar/plant.dart';

const plantMonthShortNames = [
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

const _monthsBySeason = {
  'hiver': {12, 1, 2},
  'printemps': {3, 4, 5},
  'ete': {6, 7, 8},
  'automne': {9, 10, 11},
};

const _monthNumbers = {
  'janvier': 1,
  'janv': 1,
  'jan': 1,
  'fevrier': 2,
  'fevr': 2,
  'fev': 2,
  'mars': 3,
  'mar': 3,
  'avril': 4,
  'avr': 4,
  'mai': 5,
  'juin': 6,
  'jun': 6,
  'juillet': 7,
  'juil': 7,
  'jul': 7,
  'aout': 8,
  'aou': 8,
  'septembre': 9,
  'sept': 9,
  'sep': 9,
  'octobre': 10,
  'oct': 10,
  'novembre': 11,
  'nov': 11,
  'decembre': 12,
  'dec': 12,
};

final _monthPattern = RegExp(
  r'\b(janvier|janv|jan|fevrier|fevr|fev|mars|mar|avril|avr|mai|juin|jun|juillet|juil|jul|aout|aou|septembre|sept|sep|octobre|oct|novembre|nov|decembre|dec)\b',
);

Set<int> floweringMonthsForPeriod(String? floweringPeriod) {
  if (floweringPeriod == null || floweringPeriod.trim().isEmpty) return {};

  final normalized = _normalizeFrenchText(floweringPeriod);
  final months = <int>{};
  if (RegExp(
    r"\btous\b|\btoutes\b|\btoute\s+l['’]?\s*annee\b|\btoute\s+annee\b|\bannee\s+entiere\b",
  ).hasMatch(normalized)) {
    months.addAll(List<int>.generate(12, (index) => index + 1));
  }

  final matches = _monthPattern.allMatches(normalized).toList();
  for (var index = 0; index < matches.length; index++) {
    final startMatch = matches[index];
    final startMonth = _monthNumbers[startMatch.group(1)!]!;
    months.add(startMonth);

    if (index + 1 >= matches.length) continue;
    final endMatch = matches[index + 1];
    final separator = normalized.substring(startMatch.end, endMatch.start);
    if (!RegExp(
      r"\b(?:a|au|jusque|jusqu['’]?a|jusqu['’]?au)\b|[-–—]",
    ).hasMatch(separator)) {
      continue;
    }

    final endMonth = _monthNumbers[endMatch.group(1)!]!;
    var month = startMonth;
    for (var step = 0; step < 12 && month != endMonth; step++) {
      month = month % 12 + 1;
      months.add(month);
    }
  }

  for (final entry in _monthsBySeason.entries) {
    if (RegExp('\\b${entry.key}\\b').hasMatch(normalized)) {
      months.addAll(entry.value);
    }
  }
  return months;
}

Set<int> floweringMonthsForSeason(String season) {
  final normalized = _normalizeFrenchText(season);
  return Set<int>.of(_monthsBySeason[normalized] ?? const {});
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

class PlantDataNormalizer {
  const PlantDataNormalizer._();

  static Plant normalize(Plant plant) {
    final heightDescription = _clean(plant.heightDescription);
    final heightRange = _parseDimensionRange(heightDescription);
    final hardiness = _clean(plant.hardiness);
    final hardinessTemperature =
        _parseHardinessTemperature(hardiness) ??
        plant.hardinessTemperatureCelsius;
    final pruning = _clean(plant.pruning);
    final pruningDescription = _clean(plant.pruningDescription);
    final normalizedPruning =
        _normalizeText(pruning) == _normalizeText(pruningDescription)
        ? null
        : pruning;

    return Plant(
      name: plant.name.trim(),
      scientificName: plant.scientificName,
      sourceUrl: plant.sourceUrl,
      imageUrl: plant.imageUrl,
      type: plant.type,
      heightDescription: heightDescription == null
          ? null
          : _normalizeHeightDescription(heightDescription),
      heightMinimumMeters:
          heightRange?.minimumMeters ?? plant.heightMinimumMeters,
      heightMaximumMeters:
          heightRange?.maximumMeters ?? plant.heightMaximumMeters,
      width: _normalizeDimension(plant.width),
      growth: plant.growth,
      exposure: plant.exposure,
      hardiness: hardiness,
      hardinessLabel: hardinessTemperature == null
          ? null
          : '${_formatTemperature(hardinessTemperature)}°C',
      hardinessTemperatureCelsius: hardinessTemperature,
      ph: plant.ph,
      soil: plant.soil,
      watering: plant.watering,
      floweringPeriod: plant.floweringPeriod,
      inflorescenceType: plant.inflorescenceType,
      plantingPeriod: plant.plantingPeriod,
      pruning: normalizedPruning,
      pruningDescription: pruningDescription,
      pruningPeriod: plant.pruningPeriod,
      area: plant.area,
      color: plant.color,
      flowerScent: plant.flowerScent,
      flowerBegin: plant.flowerBegin,
      flowerEnd: plant.flowerEnd,
      fruitEnd: plant.fruitEnd,
      fruitBegin: plant.fruitBegin,
      leavesEnd: plant.leavesEnd,
      leavesBegin: plant.leavesBegin,
      wish: plant.wish,
      comment: plant.comment,
      persistence: plant.persistence,
      foliageColor: plant.foliageColor,
      leavesDescription: plant.leavesDescription,
    );
  }

  static String? _normalizeDimension(String? dimension) {
    final text = _clean(dimension);
    if (text == null) return null;

    final range = _parseDimensionRange(text);
    if (range == null) return null;

    final useCentimeters = range.maximumMeters < 1;
    final unit = useCentimeters ? 'cm' : 'm';
    final scale = useCentimeters ? 100 : 1;
    final minimum = _formatDimensionNumber(range.minimumMeters * scale);
    if (range.minimumMeters == range.maximumMeters) return '$minimum $unit';

    final maximum = _formatDimensionNumber(range.maximumMeters * scale);
    return '$minimum–$maximum $unit';
  }

  static _DimensionRange? _parseDimensionRange(String? description) {
    final text = _clean(description);
    if (text == null) return null;

    final matches = RegExp(
      r'(\d+(?:[,.]\d+)?)\s*(cm|m)?\b',
      caseSensitive: false,
    ).allMatches(text).toList();
    if (matches.isEmpty) return null;

    String? defaultUnit;
    for (final match in matches) {
      final unit = match.group(2)?.toLowerCase();
      if (unit != null) {
        defaultUnit = unit;
        break;
      }
    }

    final values = <double>[];
    for (final match in matches) {
      final value = double.tryParse(match.group(1)!.replaceAll(',', '.'));
      if (value == null) continue;
      final unit = (match.group(2)?.toLowerCase() ?? defaultUnit ?? 'm');
      values.add(unit == 'cm' ? value / 100 : value);
    }
    if (values.isEmpty) return null;

    return _DimensionRange(
      values.reduce((first, second) => first < second ? first : second),
      values.reduce((first, second) => first > second ? first : second),
    );
  }

  static String _normalizeHeightDescription(String description) {
    final withoutZeroDecimals = description.replaceAllMapped(
      RegExp(r'(\d)[,.]0+(?=\D|$)'),
      (match) => match.group(1)!,
    );
    return withoutZeroDecimals.replaceAllMapped(
      RegExp(r'(\d)\.(\d)'),
      (match) => '${match.group(1)},${match.group(2)}',
    );
  }

  static double? _parseHardinessTemperature(String? hardiness) {
    final text = _clean(hardiness);
    if (text == null) return null;

    final match = RegExp(
      r'(-?\d+(?:[,.]\d+)?)\s*°?\s*C\b',
      caseSensitive: false,
    ).firstMatch(text);
    return double.tryParse(match?.group(1)?.replaceAll(',', '.') ?? '') ??
        double.tryParse(text.replaceAll(',', '.'));
  }

  static String _formatDimensionNumber(double value) {
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'\.?0+$'), '')
        .replaceAll('.', ',');
  }

  static String _formatTemperature(double temperature) {
    return temperature
        .toStringAsFixed(1)
        .replaceFirst(RegExp(r'\.0$'), '')
        .replaceAll('.', ',');
  }

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static String? _normalizeText(String? value) {
    return _clean(value)?.replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  }
}

class _DimensionRange {
  const _DimensionRange(this.minimumMeters, this.maximumMeters);

  final double minimumMeters;
  final double maximumMeters;
}
