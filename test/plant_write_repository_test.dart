import 'package:app_jar/plant_write_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('PlantWriteRepository', () {
    test('assignZone creates a link', () async {
      final db = await _createDatabase();
      addTearDown(() => db.close());

      final plantId = await db.insert('plantes', {
        'url': 'https://example.test/plant',
        'nom_complet': 'Test Plant',
      });
      final individualId = await db.insert('plant_individuals', {
        'variety_id': plantId,
      });
      final zoneId = await db.insert('zones', {
        'name': 'Test Zone',
        'setting': 'outdoor',
        'is_default': 0,
      });

      final repo = PlantWriteRepository(db);
      await repo.assignZone(individualId, zoneId);

      final links = await db.query('plant_individual_zones');
      expect(links, hasLength(1));
      expect(links.first['individual_id'], individualId);
      expect(links.first['zone_id'], zoneId);
    });

    test('assignZone is idempotent', () async {
      final db = await _createDatabase();
      addTearDown(() => db.close());

      final plantId = await db.insert('plantes', {
        'url': 'https://example.test/plant',
        'nom_complet': 'Test Plant',
      });
      final individualId = await db.insert('plant_individuals', {
        'variety_id': plantId,
      });
      final zoneId = await db.insert('zones', {
        'name': 'Test Zone',
        'setting': 'outdoor',
        'is_default': 0,
      });

      final repo = PlantWriteRepository(db);
      await repo.assignZone(individualId, zoneId);
      await repo.assignZone(individualId, zoneId);

      final links = await db.query('plant_individual_zones');
      expect(links, hasLength(1));
    });

    test('unassignZone removes a link', () async {
      final db = await _createDatabase();
      addTearDown(() => db.close());

      final plantId = await db.insert('plantes', {
        'url': 'https://example.test/plant',
        'nom_complet': 'Test Plant',
      });
      final individualId = await db.insert('plant_individuals', {
        'variety_id': plantId,
      });
      final zoneId = await db.insert('zones', {
        'name': 'Test Zone',
        'setting': 'outdoor',
        'is_default': 0,
      });
      await db.insert('plant_individual_zones', {
        'individual_id': individualId,
        'zone_id': zoneId,
      });

      final repo = PlantWriteRepository(db);
      await repo.unassignZone(individualId, zoneId);

      final links = await db.query('plant_individual_zones');
      expect(links, isEmpty);
    });

    test('createZone creates a custom zone', () async {
      final db = await _createDatabase();
      addTearDown(() => db.close());

      final repo = PlantWriteRepository(db);
      final zoneId = await repo.createZone(
        name: 'Ma Serre',
        description: 'Ma serre perso',
        setting: 'outdoor',
        exposure: ['soleil'],
        hasAutomaticWatering: 1,
      );

      expect(zoneId, greaterThan(0));
      final zones = await db.query(
        'zones',
        where: 'id = ?',
        whereArgs: [zoneId],
      );
      expect(zones, hasLength(1));
      expect(zones.first['name'], 'Ma Serre');
      expect(zones.first['setting'], 'outdoor');
      expect(zones.first['exposure'], '["soleil"]');
      expect(zones.first['is_default'], 0);
    });

    test('updateZone modifies zone conditions', () async {
      final db = await _createDatabase();
      addTearDown(() => db.close());

      final zoneId = await db.insert('zones', {
        'name': 'Test Zone',
        'setting': 'outdoor',
        'exposure': '["soleil"]',
        'is_default': 0,
      });

      final repo = PlantWriteRepository(db);
      await repo.updateZone(
        zoneId,
        exposure: ['mi-ombre', 'ombre'],
        soilMoisture: ['frais'],
      );

      final zones = await db.query(
        'zones',
        where: 'id = ?',
        whereArgs: [zoneId],
      );
      expect(zones.first['exposure'], '["mi-ombre","ombre"]');
      expect(zones.first['soil_moisture'], '["frais"]');
    });

    test('deleteZone cascades to links', () async {
      final db = await _createDatabase();
      addTearDown(() => db.close());
      await db.execute('PRAGMA foreign_keys = ON');

      final plantId = await db.insert('plantes', {
        'url': 'https://example.test/plant',
        'nom_complet': 'Test Plant',
      });
      final individualId = await db.insert('plant_individuals', {
        'variety_id': plantId,
      });
      final zoneId = await db.insert('zones', {
        'name': 'Test Zone',
        'setting': 'outdoor',
        'is_default': 0,
      });
      await db.insert('plant_individual_zones', {
        'individual_id': individualId,
        'zone_id': zoneId,
      });

      final repo = PlantWriteRepository(db);
      await repo.deleteZone(zoneId);

      final links = await db.query('plant_individual_zones');
      expect(links, isEmpty);
    });
    test('assignZoneToPlant creates and removes a variety-zone link', () async {
      final db = await _createDatabase();
      addTearDown(() => db.close());

      const sourceUrl = 'https://example.test/plant';
      final plantId = await db.insert('plantes', {
        'url': sourceUrl,
        'nom_complet': 'Test Plant',
      });
      final otherPlantId = await db.insert('plantes', {
        'url': 'https://example.test/other',
        'nom_complet': 'Other Plant',
      });
      final otherIndividualId = await db.insert('plant_individuals', {
        'variety_id': otherPlantId,
      });
      final zoneId = await db.insert('zones', {
        'name': 'Test Zone',
        'setting': 'outdoor',
        'is_default': 0,
      });
      await db.insert('plant_individual_zones', {
        'individual_id': otherIndividualId,
        'zone_id': zoneId,
      });

      final repo = PlantWriteRepository(db);
      await repo.assignZoneToPlant(sourceUrl, zoneId);
      await repo.assignZoneToPlant(sourceUrl, zoneId);

      var links = await db.query('plant_individual_zones');
      expect(links, hasLength(2));
      final plantLink = links.singleWhere(
        (link) => link['individual_id'] != otherIndividualId,
      );
      final individual = await db.query(
        'plant_individuals',
        where: 'id = ?',
        whereArgs: [plantLink['individual_id']],
      );
      expect(individual.single['variety_id'], plantId);

      await repo.unassignZoneFromPlant(sourceUrl, zoneId);

      links = await db.query('plant_individual_zones');
      expect(links, hasLength(1));
      expect(links.single['individual_id'], otherIndividualId);
    });

    test(
      'createZone throws ZoneNameExistsException on duplicate name',
      () async {
        final db = await _createDatabase();
        addTearDown(() => db.close());

        final repo = PlantWriteRepository(db);
        await repo.createZone(name: 'Ma Zone', setting: 'outdoor');

        expect(
          () => repo.createZone(name: 'Ma Zone', setting: 'indoor'),
          throwsA(isA<ZoneNameExistsException>()),
        );
      },
    );
  });
}

Future<Database> _createDatabase() async {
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
