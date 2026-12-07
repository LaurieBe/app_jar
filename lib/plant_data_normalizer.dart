import 'package:app_jar/plant.dart';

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
    return double.tryParse(
          match?.group(1)?.replaceAll(',', '.') ?? '',
        ) ??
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
