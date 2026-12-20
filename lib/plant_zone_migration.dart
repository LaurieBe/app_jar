import 'dart:convert';
import 'package:sqflite/sqflite.dart';

bool isZoneMigrationNeeded(int oldVersion) => oldVersion < 4;

class PlantZoneMigration {
  const PlantZoneMigration._();

  static const _defaultZones = [
    {
      'name': 'Maison — salon',
      'description': 'Indoor, pièce de vie',
      'setting': 'indoor',
      'exposure': ['mi-ombre', 'ombre'],
      'soil_type': null,
      'soil_ph': null,
      'soil_moisture': null,
      'has_automatic_watering': 0,
      'is_default': 1,
    },
    {
      'name': 'Maison — salle de bain',
      'description': 'Indoor, humide',
      'setting': 'indoor',
      'exposure': ['ombre'],
      'soil_type': null,
      'soil_ph': null,
      'soil_moisture': ['humide'],
      'has_automatic_watering': 0,
      'is_default': 1,
    },
    {
      'name': 'Serre',
      'description': 'Serre chauffée ou non',
      'setting': 'outdoor',
      'exposure': ['soleil', 'mi-ombre'],
      'soil_type': null,
      'soil_ph': null,
      'soil_moisture': null,
      'has_automatic_watering': 1,
      'is_default': 1,
    },
    {
      'name': 'Jardin — ombre',
      'description': "Extérieur, à l'ombre",
      'setting': 'outdoor',
      'exposure': ['ombre'],
      'soil_type': null,
      'soil_ph': null,
      'soil_moisture': ['frais', 'humide'],
      'has_automatic_watering': 0,
      'is_default': 1,
    },
    {
      'name': 'Jardin — soleil',
      'description': 'Extérieur, ensoleillé',
      'setting': 'outdoor',
      'exposure': ['soleil'],
      'soil_type': null,
      'soil_ph': null,
      'soil_moisture': ['sec'],
      'has_automatic_watering': 0,
      'is_default': 1,
    },
  ];

  static Future<void> migrate(Database db) async {
    await db.transaction((txn) async {
      // 1. Create zones table
      await txn.execute('''
        CREATE TABLE IF NOT EXISTS zones (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE,
          description TEXT,
          setting TEXT NOT NULL,
          exposure TEXT,
          soil_type TEXT,
          soil_ph TEXT,
          soil_moisture TEXT,
          has_automatic_watering INTEGER,
          is_default INTEGER NOT NULL DEFAULT 0
        )
      ''');

      // 2. Insert default zones
      for (final zone in _defaultZones) {
        await txn.insert('zones', {
          'name': zone['name'],
          'description': zone['description'],
          'setting': zone['setting'],
          'exposure': _encodeList(zone['exposure'] as List<String>?),
          'soil_type': _encodeList(zone['soil_type'] as List<String>?),
          'soil_ph': _encodeList(zone['soil_ph'] as List<String>?),
          'soil_moisture': _encodeList(zone['soil_moisture'] as List<String>?),
          'has_automatic_watering': zone['has_automatic_watering'],
          'is_default': zone['is_default'],
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }

      // 3. Create plant_individual_zones table
      await txn.execute('''
        CREATE TABLE IF NOT EXISTS plant_individual_zones (
          individual_id INTEGER NOT NULL,
          zone_id INTEGER NOT NULL,
          PRIMARY KEY (individual_id, zone_id),
          FOREIGN KEY (individual_id) REFERENCES plant_individuals(id) ON DELETE CASCADE,
          FOREIGN KEY (zone_id) REFERENCES zones(id) ON DELETE CASCADE
        )
      ''');

      // 4. Add override columns to plant_individuals
      final columns = await txn.rawQuery(
        'PRAGMA table_info(plant_individuals)',
      );
      final columnNames = columns.map((c) => c['name']?.toString()).toSet();

      if (!columnNames.contains('exposure_override')) {
        await txn.execute(
          'ALTER TABLE plant_individuals ADD COLUMN exposure_override TEXT',
        );
      }
      if (!columnNames.contains('soil_type_override')) {
        await txn.execute(
          'ALTER TABLE plant_individuals ADD COLUMN soil_type_override TEXT',
        );
      }
      if (!columnNames.contains('soil_ph_override')) {
        await txn.execute(
          'ALTER TABLE plant_individuals ADD COLUMN soil_ph_override TEXT',
        );
      }
      if (!columnNames.contains('soil_moisture_override')) {
        await txn.execute(
          'ALTER TABLE plant_individuals ADD COLUMN soil_moisture_override TEXT',
        );
      }
      if (!columnNames.contains('automatic_watering_override')) {
        await txn.execute(
          'ALTER TABLE plant_individuals ADD COLUMN automatic_watering_override INTEGER',
        );
      }

      // 5. Backfill: link individuals with area to zones
      final individuals = await txn.query(
        'plant_individuals',
        columns: ['id', 'area'],
        where: "area IS NOT NULL AND area != ''",
      );

      for (final ind in individuals) {
        final area = ind['area']?.toString().trim();
        if (area == null || area.isEmpty) continue;

        // Find or create a zone matching the area name (case-insensitive)
        final existingZones = await txn.query(
          'zones',
          where: 'LOWER(name) = LOWER(?)',
          whereArgs: [area],
        );

        int zoneId;
        if (existingZones.isNotEmpty) {
          zoneId = (existingZones.first['id'] as num).toInt();
        } else {
          // Create a new custom zone
          zoneId = await txn.insert('zones', {
            'name': area,
            'description': null,
            'setting': 'outdoor',
            'exposure': null,
            'soil_type': null,
            'soil_ph': null,
            'soil_moisture': null,
            'has_automatic_watering': null,
            'is_default': 0,
          });
        }

        // Create the link if it doesn't exist
        await txn.insert('plant_individual_zones', {
          'individual_id': ind['id'],
          'zone_id': zoneId,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
  }

  static String? _encodeList(List<String>? list) {
    if (list == null) return null;
    return jsonEncode(list);
  }
}
