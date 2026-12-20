import 'package:app_jar/plant_zone_migration.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('migrate creates zones table with 5 default zones', () async {
    final db = await _createVersion3Database();
    addTearDown(() => db.close());

    await PlantZoneMigration.migrate(db);

    final zones = await db.query('zones');
    expect(zones, hasLength(5));

    final names = zones.map((z) => z['name']).toList();
    expect(names, contains('Maison — salon'));
    expect(names, contains('Maison — salle de bain'));
    expect(names, contains('Serre'));
    expect(names, contains('Jardin — ombre'));
    expect(names, contains('Jardin — soleil'));
  });

  test('migrate creates plant_individual_zones table', () async {
    final db = await _createVersion3Database();
    addTearDown(() => db.close());

    await PlantZoneMigration.migrate(db);

    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='plant_individual_zones'",
    );
    expect(tables, hasLength(1));
  });

  test('migrate adds override columns to plant_individuals', () async {
    final db = await _createVersion3Database();
    addTearDown(() => db.close());

    await PlantZoneMigration.migrate(db);

    final columns = await db.rawQuery('PRAGMA table_info(plant_individuals)');
    final columnNames = columns.map((c) => c['name']).toList();

    expect(columnNames, contains('exposure_override'));
    expect(columnNames, contains('soil_type_override'));
    expect(columnNames, contains('soil_ph_override'));
    expect(columnNames, contains('soil_moisture_override'));
    expect(columnNames, contains('automatic_watering_override'));
  });

  test('migrate backfills individual area to zone link', () async {
    final db = await _createVersion3Database();
    addTearDown(() => db.close());

    // Insert a plant and an individual with area
    final plantId = await db.insert('plantes', {
      'url': 'https://example.test/one',
      'nom_complet': 'Test Plant',
    });
    final individualId = await db.insert('plant_individuals', {
      'variety_id': plantId,
      'area': 'Salon',
      'wish': 'Test wish',
    });

    await PlantZoneMigration.migrate(db);

    // Check that a zone was created or found for 'Salon'
    final zones = await db.query(
      'zones',
      where: 'name = ?',
      whereArgs: ['Salon'],
    );
    expect(zones, hasLength(1));
    final zoneId = zones.first['id'];

    // Check that the link was created
    final links = await db.query(
      'plant_individual_zones',
      where: 'individual_id = ? AND zone_id = ?',
      whereArgs: [individualId, zoneId],
    );
    expect(links, hasLength(1));
  });

  test('migration gate rejects version 4 and above', () {
    expect(isZoneMigrationNeeded(3), isTrue);
    expect(isZoneMigrationNeeded(4), isFalse);
    expect(isZoneMigrationNeeded(5), isFalse);
  });

  test('default zones have correct JSON array values', () async {
    final db = await _createVersion3Database();
    addTearDown(() => db.close());

    await PlantZoneMigration.migrate(db);

    final salon = (await db.query(
      'zones',
      where: 'name = ?',
      whereArgs: ['Maison — salon'],
    )).single;
    expect(salon['setting'], 'indoor');
    expect(salon['exposure'], '["mi-ombre","ombre"]');
    expect(salon['has_automatic_watering'], 0);
    expect(salon['is_default'], 1);

    final serre = (await db.query(
      'zones',
      where: 'name = ?',
      whereArgs: ['Serre'],
    )).single;
    expect(serre['setting'], 'outdoor');
    expect(serre['exposure'], '["soleil","mi-ombre"]');
    expect(serre['has_automatic_watering'], 1);
  });
}

Future<Database> _createVersion3Database() async {
  return openDatabase(
    inMemoryDatabasePath,
    version: 3,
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
          FOREIGN KEY (variety_id) REFERENCES plantes(id) ON DELETE CASCADE
        )
      ''');
    },
  );
}
