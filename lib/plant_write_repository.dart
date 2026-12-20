import 'dart:convert';
import 'package:sqflite/sqflite.dart';

class ZoneNameExistsException implements Exception {
  final String name;
  const ZoneNameExistsException(this.name);

  @override
  String toString() => 'Une zone avec le nom "$name" existe déjà.';
}

class PlantWriteRepository {
  const PlantWriteRepository(this._db);

  final Database _db;

  /// Associe un individu à une zone. Ignore si le lien existe déjà.
  Future<void> assignZone(int individualId, int zoneId) async {
    await _db.insert('plant_individual_zones', {
      'individual_id': individualId,
      'zone_id': zoneId,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  /// Dissociate un individu d'une zone.
  Future<void> unassignZone(int individualId, int zoneId) async {
    await _db.delete(
      'plant_individual_zones',
      where: 'individual_id = ? AND zone_id = ?',
      whereArgs: [individualId, zoneId],
    );
  }

  /// Crée une nouvelle zone personnalisée.
  /// Lève [ZoneNameExistsException] si le nom existe déjà.
  Future<int> createZone({
    required String name,
    String? description,
    required String setting,
    List<String>? exposure,
    List<String>? soilType,
    List<String>? soilPh,
    List<String>? soilMoisture,
    int? hasAutomaticWatering,
  }) async {
    try {
      return await _db.insert('zones', {
        'name': name,
        'description': description,
        'setting': setting,
        'exposure': _encodeList(exposure),
        'soil_type': _encodeList(soilType),
        'soil_ph': _encodeList(soilPh),
        'soil_moisture': _encodeList(soilMoisture),
        'has_automatic_watering': hasAutomaticWatering,
        'is_default': 0,
      });
    } on DatabaseException catch (e) {
      if (e.toString().contains('UNIQUE constraint failed: zones.name')) {
        throw ZoneNameExistsException(name);
      }
      rethrow;
    }
  }

  /// Met à jour les conditions d'une zone.
  /// Lève [ZoneNameExistsException] si le nom existe déjà (autre zone).
  Future<void> updateZone(
    int zoneId, {
    String? name,
    String? description,
    String? setting,
    List<String>? exposure,
    List<String>? soilType,
    List<String>? soilPh,
    List<String>? soilMoisture,
    int? hasAutomaticWatering,
  }) async {
    final updates = <String, dynamic>{};
    if (name != null) updates['name'] = name;
    if (description != null) updates['description'] = description;
    if (setting != null) updates['setting'] = setting;
    if (exposure != null) updates['exposure'] = _encodeList(exposure);
    if (soilType != null) updates['soil_type'] = _encodeList(soilType);
    if (soilPh != null) updates['soil_ph'] = _encodeList(soilPh);
    if (soilMoisture != null) {
      updates['soil_moisture'] = _encodeList(soilMoisture);
    }
    if (hasAutomaticWatering != null) {
      updates['has_automatic_watering'] = hasAutomaticWatering;
    }

    if (updates.isNotEmpty) {
      try {
        await _db.update(
          'zones',
          updates,
          where: 'id = ?',
          whereArgs: [zoneId],
        );
      } on DatabaseException catch (e) {
        if (e.toString().contains('UNIQUE constraint failed: zones.name')) {
          throw ZoneNameExistsException(name ?? '');
        }
        rethrow;
      }
    }
  }

  /// Met à jour les surcharges de conditions d'un individu.
  Future<void> updateIndividualOverrides(
    int individualId, {
    List<String>? exposureOverride,
    List<String>? soilTypeOverride,
    List<String>? soilPhOverride,
    List<String>? soilMoistureOverride,
    int? automaticWateringOverride,
  }) async {
    final updates = <String, dynamic>{};
    if (exposureOverride != null) {
      updates['exposure_override'] = _encodeList(exposureOverride);
    }
    if (soilTypeOverride != null) {
      updates['soil_type_override'] = _encodeList(soilTypeOverride);
    }
    if (soilPhOverride != null) {
      updates['soil_ph_override'] = _encodeList(soilPhOverride);
    }
    if (soilMoistureOverride != null) {
      updates['soil_moisture_override'] = _encodeList(soilMoistureOverride);
    }
    if (automaticWateringOverride != null) {
      updates['automatic_watering_override'] = automaticWateringOverride;
    }

    if (updates.isNotEmpty) {
      await _db.update(
        'plant_individuals',
        updates,
        where: 'id = ?',
        whereArgs: [individualId],
      );
    }
  }

  /// Supprime une zone. Les liens sont supprimés en cascade.
  Future<void> deleteZone(int zoneId) async {
    await _db.delete('zones', where: 'id = ?', whereArgs: [zoneId]);
  }
}

String? _encodeList(List<String>? list) {
  if (list == null) return null;
  return jsonEncode(list);
}
