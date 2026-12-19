import 'package:sqflite/sqflite.dart';

import 'plant_individual.dart';
import 'plant_variety.dart';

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
}
