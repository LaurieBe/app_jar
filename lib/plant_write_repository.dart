import 'package:sqflite/sqflite.dart';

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
    return _db.insert('zones', {
      'name': name,
      'description': description,
      'setting': setting,
      'exposure': exposure != null ? _encodeList(exposure) : null,
      'soil_type': soilType != null ? _encodeList(soilType) : null,
      'soil_ph': soilPh != null ? _encodeList(soilPh) : null,
      'soil_moisture': soilMoisture != null ? _encodeList(soilMoisture) : null,
      'has_automatic_watering': hasAutomaticWatering,
      'is_default': 0,
    });
  }

  /// Met à jour les conditions d'une zone.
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
      await _db.update('zones', updates, where: 'id = ?', whereArgs: [zoneId]);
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
  return list.isEmpty ? '[]' : '[${list.map((e) => '"$e"').join(',')}]';
}
