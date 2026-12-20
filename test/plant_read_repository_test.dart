import 'package:app_jar/plant_read_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Zone readings', () {
    test('loadZones returns zones with parsed JSON arrays', () async {
      final db = await _createVersion4Database();
      addTearDown(() => db.close());

      await db.insert('zones', {
        'name': 'Test Zone',
        'description': 'A test',
        'setting': 'outdoor',
        'exposure': '["soleil", "mi-ombre"]',
        'soil_type': '["argileux"]',
        'soil_ph': null,
        'soil_moisture': '["frais", "humide"]',
        'has_automatic_watering': 1,
        'is_default': 0,
      });

      final repo = PlantReadRepository(db);
      final zones = await repo.loadZones();

      expect(zones, hasLength(1));
      expect(zones.first.name, 'Test Zone');
      expect(zones.first.setting, 'outdoor');
      expect(zones.first.exposure, ['soleil', 'mi-ombre']);
      expect(zones.first.soilType, ['argileux']);
      expect(zones.first.soilPh, isNull);
      expect(zones.first.soilMoisture, ['frais', 'humide']);
      expect(zones.first.hasAutomaticWatering, 1);
      expect(zones.first.isDefault, false);
    });
  });

  group('Condition resolution', () {
    test(
      'resolveConditions returns zone conditions when no override',
      () async {
        final db = await _createVersion4Database();
        addTearDown(() => db.close());

        final plantId = await db.insert('plantes', {
          'url': 'https://example.test/plant',
          'nom_complet': 'Test Plant',
        });
        final individualId = await db.insert('plant_individuals', {
          'variety_id': plantId,
        });
        final zoneId = await db.insert('zones', {
          'name': 'Sunny Zone',
          'setting': 'outdoor',
          'exposure': '["soleil"]',
          'soil_type': '["argileux"]',
          'soil_ph': '["neutre"]',
          'soil_moisture': '["sec"]',
          'has_automatic_watering': 0,
          'is_default': 0,
        });
        await db.insert('plant_individual_zones', {
          'individual_id': individualId,
          'zone_id': zoneId,
        });

        final repo = PlantReadRepository(db);
        final conditions = await repo.resolveConditions(individualId);

        expect(conditions.exposure, ['soleil']);
        expect(conditions.soilType, ['argileux']);
        expect(conditions.soilPh, ['neutre']);
        expect(conditions.soilMoisture, ['sec']);
        expect(conditions.automaticWatering, 0);
      },
    );

    test('resolveConditions returns override when present', () async {
      final db = await _createVersion4Database();
      addTearDown(() => db.close());

      final plantId = await db.insert('plantes', {
        'url': 'https://example.test/plant',
        'nom_complet': 'Test Plant',
      });
      final individualId = await db.insert('plant_individuals', {
        'variety_id': plantId,
        'exposure_override': '["mi-ombre"]',
        'soil_moisture_override': '["humide"]',
        'automatic_watering_override': 1,
      });
      final zoneId = await db.insert('zones', {
        'name': 'Sunny Zone',
        'setting': 'outdoor',
        'exposure': '["soleil"]',
        'soil_moisture': '["sec"]',
        'has_automatic_watering': 0,
        'is_default': 0,
      });
      await db.insert('plant_individual_zones', {
        'individual_id': individualId,
        'zone_id': zoneId,
      });

      final repo = PlantReadRepository(db);
      final conditions = await repo.resolveConditions(individualId);

      expect(conditions.exposure, ['mi-ombre']);
      expect(conditions.soilMoisture, ['humide']);
      expect(conditions.automaticWatering, 1);
      // soilType and soilPh come from zone (no override)
      expect(conditions.soilType, isNull);
      expect(conditions.soilPh, isNull);
    });

    test(
      'resolveConditions returns null when no zone and no override',
      () async {
        final db = await _createVersion4Database();
        addTearDown(() => db.close());

        final plantId = await db.insert('plantes', {
          'url': 'https://example.test/plant',
          'nom_complet': 'Test Plant',
        });
        final individualId = await db.insert('plant_individuals', {
          'variety_id': plantId,
        });

        final repo = PlantReadRepository(db);
        final conditions = await repo.resolveConditions(individualId);

        expect(conditions.exposure, isNull);
        expect(conditions.soilType, isNull);
        expect(conditions.soilPh, isNull);
        expect(conditions.soilMoisture, isNull);
        expect(conditions.automaticWatering, isNull);
      },
    );

    test('resolveConditions uses first zone when multiple zones', () async {
      final db = await _createVersion4Database();
      addTearDown(() => db.close());

      final plantId = await db.insert('plantes', {
        'url': 'https://example.test/plant',
        'nom_complet': 'Test Plant',
      });
      final individualId = await db.insert('plant_individuals', {
        'variety_id': plantId,
      });
      final zone1Id = await db.insert('zones', {
        'name': 'Zone A',
        'setting': 'outdoor',
        'exposure': '["soleil"]',
        'is_default': 0,
      });
      final zone2Id = await db.insert('zones', {
        'name': 'Zone B',
        'setting': 'indoor',
        'exposure': '["ombre"]',
        'is_default': 0,
      });
      await db.insert('plant_individual_zones', {
        'individual_id': individualId,
        'zone_id': zone1Id,
      });
      await db.insert('plant_individual_zones', {
        'individual_id': individualId,
        'zone_id': zone2Id,
      });

      final repo = PlantReadRepository(db);
      final conditions = await repo.resolveConditions(individualId);

      // Should use the first zone by zone id
      expect(conditions.exposure, ['soleil']);
    });
  });

  group('loadIndividualsWithZones', () {
    test('returns individuals with their zones', () async {
      final db = await _createVersion4Database();
      addTearDown(() => db.close());

      final plantId = await db.insert('plantes', {
        'url': 'https://example.test/plant',
        'nom_complet': 'Test Plant',
      });
      final individualId = await db.insert('plant_individuals', {
        'variety_id': plantId,
        'wish': 'My wish',
      });
      final zoneId = await db.insert('zones', {
        'name': 'My Zone',
        'setting': 'indoor',
        'is_default': 0,
      });
      await db.insert('plant_individual_zones', {
        'individual_id': individualId,
        'zone_id': zoneId,
      });

      final repo = PlantReadRepository(db);
      final results = await repo.loadIndividualsWithZones();

      expect(results, hasLength(1));
      expect(results.first.individual.id, individualId);
      expect(results.first.individual.wish, 'My wish');
      expect(results.first.zones, hasLength(1));
      expect(results.first.zones.first.name, 'My Zone');
    });

    test('filters individuals by variety source URL', () async {
      final db = await _createVersion4Database();
      addTearDown(() => db.close());

      final rosierId = await db.insert('plantes', {
        'url': 'https://example.test/rosier',
        'nom_complet': 'Rosier',
      });
      final lavandeId = await db.insert('plantes', {
        'url': 'https://example.test/lavande',
        'nom_complet': 'Lavande',
      });
      final firstRosierIndividualId = await db.insert('plant_individuals', {
        'variety_id': rosierId,
      });
      final secondRosierIndividualId = await db.insert('plant_individuals', {
        'variety_id': rosierId,
      });
      final lavandeIndividualId = await db.insert('plant_individuals', {
        'variety_id': lavandeId,
      });
      final rosierZoneId = await db.insert('zones', {
        'name': 'Serre',
        'setting': 'outdoor',
        'is_default': 0,
      });
      final lavandeZoneId = await db.insert('zones', {
        'name': 'Jardin',
        'setting': 'outdoor',
        'is_default': 0,
      });
      await db.insert('plant_individual_zones', {
        'individual_id': firstRosierIndividualId,
        'zone_id': rosierZoneId,
      });
      await db.insert('plant_individual_zones', {
        'individual_id': lavandeIndividualId,
        'zone_id': lavandeZoneId,
      });

      final results = await PlantReadRepository(
        db,
      ).loadIndividualsWithZonesForSourceUrl('https://example.test/rosier');

      expect(results, hasLength(2));
      expect(
        results.map((result) => result.individual.id),
        containsAll([firstRosierIndividualId, secondRosierIndividualId]),
      );
      expect(
        results.every(
          (result) =>
              result.individual.variety.sourceUrl ==
              'https://example.test/rosier',
        ),
        isTrue,
      );
      expect(
        results
            .firstWhere(
              (result) => result.individual.id == firstRosierIndividualId,
            )
            .zones
            .map((zone) => zone.id),
        [rosierZoneId],
      );
    });
  });
}

Future<Database> _createVersion4Database() async {
  return openDatabase(
    inMemoryDatabasePath,
    version: 4,
    onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE plantes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          url TEXT UNIQUE,
          nom_complet TEXT
        )
      ''');
      await db.execute('''
        CREATE TABLE plant_individuals (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          variety_id INTEGER NOT NULL,
          area TEXT,
          wish TEXT,
          exposure_override TEXT,
          soil_type_override TEXT,
          soil_ph_override TEXT,
          soil_moisture_override TEXT,
          automatic_watering_override INTEGER,
          FOREIGN KEY (variety_id) REFERENCES plantes(id) ON DELETE CASCADE
        )
      ''');
      await db.execute('''
        CREATE TABLE zones (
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
      await db.execute('''
        CREATE TABLE plant_individual_zones (
          individual_id INTEGER NOT NULL,
          zone_id INTEGER NOT NULL,
          PRIMARY KEY (individual_id, zone_id),
          FOREIGN KEY (individual_id) REFERENCES plant_individuals(id) ON DELETE CASCADE,
          FOREIGN KEY (zone_id) REFERENCES zones(id) ON DELETE CASCADE
        )
      ''');
    },
  );
}
