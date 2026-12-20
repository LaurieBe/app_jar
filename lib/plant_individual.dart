import 'dart:convert';
import 'plant_variety.dart';

class PlantIndividual {
  const PlantIndividual({
    required this.id,
    required this.variety,
    this.area,
    this.wish,
    this.exposureOverride,
    this.soilTypeOverride,
    this.soilPhOverride,
    this.soilMoistureOverride,
    this.automaticWateringOverride,
  });

  factory PlantIndividual.fromMap(
    Map<String, dynamic> map,
    PlantVariety variety,
  ) {
    return PlantIndividual(
      id: (map['individual_id'] as num).toInt(),
      variety: variety,
      area: map['individual_area']?.toString(),
      wish: map['individual_wish']?.toString(),
      exposureOverride: _parseJsonList(map['exposure_override']),
      soilTypeOverride: _parseJsonList(map['soil_type_override']),
      soilPhOverride: _parseJsonList(map['soil_ph_override']),
      soilMoistureOverride: _parseJsonList(map['soil_moisture_override']),
      automaticWateringOverride: (map['automatic_watering_override'] as num?)
          ?.toInt(),
    );
  }

  final int id;
  final PlantVariety variety;
  final String? area;
  final String? wish;
  final List<String>? exposureOverride;
  final List<String>? soilTypeOverride;
  final List<String>? soilPhOverride;
  final List<String>? soilMoistureOverride;
  final int? automaticWateringOverride;
}

List<String>? _parseJsonList(dynamic value) {
  if (value == null) return null;
  final text = value.toString();
  if (text.isEmpty) return null;
  try {
    final decoded = jsonDecode(text);
    if (decoded is List) {
      return decoded.map((e) => e.toString()).toList();
    }
    return null;
  } catch (_) {
    return null;
  }
}
