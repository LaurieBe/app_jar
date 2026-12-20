import 'dart:convert';

class Zone {
  const Zone({
    required this.id,
    required this.name,
    this.description,
    required this.setting,
    this.exposure,
    this.soilType,
    this.soilPh,
    this.soilMoisture,
    this.hasAutomaticWatering,
    required this.isDefault,
  });

  factory Zone.fromMap(Map<String, dynamic> map) {
    return Zone(
      id: (map['id'] as num).toInt(),
      name: map['name']?.toString() ?? '',
      description: map['description']?.toString(),
      setting: map['setting']?.toString() ?? 'outdoor',
      exposure: _parseJsonList(map['exposure']),
      soilType: _parseJsonList(map['soil_type']),
      soilPh: _parseJsonList(map['soil_ph']),
      soilMoisture: _parseJsonList(map['soil_moisture']),
      hasAutomaticWatering: (map['has_automatic_watering'] as num?)?.toInt(),
      isDefault: (map['is_default'] as num?)?.toInt() == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'setting': setting,
      'exposure': _encodeJsonList(exposure),
      'soil_type': _encodeJsonList(soilType),
      'soil_ph': _encodeJsonList(soilPh),
      'soil_moisture': _encodeJsonList(soilMoisture),
      'has_automatic_watering': hasAutomaticWatering,
      'is_default': isDefault ? 1 : 0,
    };
  }

  final int id;
  final String name;
  final String? description;
  final String setting;
  final List<String>? exposure;
  final List<String>? soilType;
  final List<String>? soilPh;
  final List<String>? soilMoisture;
  final int? hasAutomaticWatering;
  final bool isDefault;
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

String? _encodeJsonList(List<String>? list) {
  if (list == null) return null;
  return jsonEncode(list);
}
