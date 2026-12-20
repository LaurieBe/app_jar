import 'dart:convert';
import 'package:sqflite/sqflite.dart';

import 'plant_individual.dart';
import 'plant_variety.dart';
import 'zone.dart';

class PlantIndividualWithZones {
  const PlantIndividualWithZones({
    required this.individual,
    required this.zones,
  });

  final PlantIndividual individual;
  final List<Zone> zones;
}

class ResolvedConditions {
  const ResolvedConditions({
    this.exposure,
    this.soilType,
    this.soilPh,
    this.soilMoisture,
    this.automaticWatering,
  });

  final List<String>? exposure;
  final List<String>? soilType;
  final List<String>? soilPh;
  final List<String>? soilMoisture;
  final int? automaticWatering;
}

class PlantReadRepository {
  const PlantReadRepository(this._db);

  final Database _db;

  Future<List<PlantVariety>> loadVarieties() async {
    final maps = await _db.query('plantes');
    return maps.map(PlantVariety.fromMap).toList();
  }

  Future<List<PlantIndividual>> loadIndividuals() async {
    final maps = await _db.rawQuery('''
      SELECT
        i.id AS individual_id,
        i.area AS individual_area,
        i.wish AS individual_wish,
        i.exposure_override,
        i.soil_type_override,
        i.soil_ph_override,
        i.soil_moisture_override,
        i.automatic_watering_override,
        p.*
      FROM plant_individuals i
      JOIN plantes p ON p.id = i.variety_id
      ORDER BY i.id
    ''');

    return maps.map((map) {
      final variety = PlantVariety.fromMap(map);
      return PlantIndividual.fromMap(map, variety);
    }).toList();
  }

  Future<List<Zone>> loadZones() async {
    final maps = await _db.query('zones', orderBy: 'id');
    return maps.map(Zone.fromMap).toList();
  }

  Future<List<PlantIndividualWithZones>> loadIndividualsWithZones() {
    return _loadIndividualsWithZones();
  }

  Future<List<PlantIndividualWithZones>> loadIndividualsWithZonesForSourceUrl(
    String sourceUrl,
  ) {
    return _loadIndividualsWithZones(sourceUrl: sourceUrl);
  }

  Future<List<PlantIndividualWithZones>> _loadIndividualsWithZones({
    String? sourceUrl,
  }) async {
    final individualMaps = await _db.rawQuery('''
      SELECT
        i.id AS individual_id,
        i.area AS individual_area,
        i.wish AS individual_wish,
        i.exposure_override,
        i.soil_type_override,
        i.soil_ph_override,
        i.soil_moisture_override,
        i.automatic_watering_override,
        p.*
      FROM plant_individuals i
      JOIN plantes p ON p.id = i.variety_id
      ${sourceUrl == null ? '' : 'WHERE p.url = ?'}
      ORDER BY i.id
    ''', sourceUrl == null ? const <Object?>[] : <Object?>[sourceUrl]);

    final result = <PlantIndividualWithZones>[];
    for (final map in individualMaps) {
      final variety = PlantVariety.fromMap(map);
      final individual = PlantIndividual.fromMap(map, variety);

      final zoneMaps = await _db.rawQuery(
        '''
        SELECT z.*
        FROM zones z
        JOIN plant_individual_zones iz ON iz.zone_id = z.id
        WHERE iz.individual_id = ?
        ORDER BY z.id
      ''',
        [individual.id],
      );
      final zones = zoneMaps.map(Zone.fromMap).toList();

      result.add(
        PlantIndividualWithZones(individual: individual, zones: zones),
      );
    }
    return result;
  }

  Future<ResolvedConditions> resolveConditions(int individualId) async {
    // 1. Get the individual's overrides
    final indMaps = await _db.query(
      'plant_individuals',
      where: 'id = ?',
      whereArgs: [individualId],
    );
    if (indMaps.isEmpty) {
      return const ResolvedConditions();
    }
    final indMap = indMaps.first;

    final exposureOverride = _parseJsonList(indMap['exposure_override']);
    final soilTypeOverride = _parseJsonList(indMap['soil_type_override']);
    final soilPhOverride = _parseJsonList(indMap['soil_ph_override']);
    final soilMoistureOverride = _parseJsonList(
      indMap['soil_moisture_override'],
    );
    final wateringOverride = (indMap['automatic_watering_override'] as num?)
        ?.toInt();

    // 2. Get the individual's zones
    final zoneMaps = await _db.rawQuery(
      '''
      SELECT z.*
      FROM zones z
      JOIN plant_individual_zones iz ON iz.zone_id = z.id
      WHERE iz.individual_id = ?
      ORDER BY z.id
    ''',
      [individualId],
    );
    final zones = zoneMaps.map(Zone.fromMap).toList();

    // 3. Resolve each condition: override > first zone > null
    final firstZone = zones.isNotEmpty ? zones.first : null;

    return ResolvedConditions(
      exposure: exposureOverride ?? firstZone?.exposure,
      soilType: soilTypeOverride ?? firstZone?.soilType,
      soilPh: soilPhOverride ?? firstZone?.soilPh,
      soilMoisture: soilMoistureOverride ?? firstZone?.soilMoisture,
      automaticWatering: wateringOverride ?? firstZone?.hasAutomaticWatering,
    );
  }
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
