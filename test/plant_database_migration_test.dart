import 'package:app_jar/plant_database_migration.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test(
    'migrate creates initial individuals and copies personal fields',
    () async {
      final db = await _createLegacyDatabase(withPersonalColumns: true);
      addTearDown(() => db.close());
      final firstId = await db.insert('plantes', {
        'url': 'https://example.test/one',
        'nom_complet': 'One',
        'area': 'Salon',
        'wish': 'First wish',
      });
      final secondId = await db.insert('plantes', {
        'url': 'https://example.test/two',
        'nom_complet': 'Two',
        'area': 'Serre',
        'wish': 'Second wish',
      });

      await PlantDatabaseMigration.migrate(db);

      final individuals = await db.query('plant_individuals');
      expect(individuals, hasLength(2));
      expect(individuals.map((row) => row['variety_id']), [firstId, secondId]);
      expect(individuals[0]['area'], 'Salon');
      expect(individuals[0]['wish'], 'First wish');
      expect(individuals[1]['area'], 'Serre');
      expect(individuals[1]['wish'], 'Second wish');
    },
  );

  test('migrate uses null when personal columns are absent', () async {
    final db = await _createLegacyDatabase(withPersonalColumns: false);
    addTearDown(() => db.close());
    await db.insert('plantes', {
      'url': 'https://example.test/one',
      'nom_complet': 'One',
    });

    await PlantDatabaseMigration.migrate(db);

    final individual = (await db.query('plant_individuals')).single;
    expect(individual['area'], isNull);
    expect(individual['wish'], isNull);
  });

  test('migration gate backfills individuals for version 4 databases', () {
    expect(isPlantIndividualMigrationNeeded(2), isTrue);
    expect(isPlantIndividualMigrationNeeded(3), isTrue);
    expect(isPlantIndividualMigrationNeeded(4), isTrue);
    expect(isPlantIndividualMigrationNeeded(5), isFalse);
  });

  test('deleting a variety cascades to its individual', () async {
    final db = await _createLegacyDatabase(withPersonalColumns: false);
    addTearDown(() => db.close());
    await db.execute('PRAGMA foreign_keys = ON');
    final varietyId = await db.insert('plantes', {
      'url': 'https://example.test/one',
      'nom_complet': 'One',
    });
    await PlantDatabaseMigration.migrate(db);

    await db.delete('plantes', where: 'id = ?', whereArgs: [varietyId]);

    expect(await db.query('plant_individuals'), isEmpty);
  });
}

Future<Database> _createLegacyDatabase({
  required bool withPersonalColumns,
}) async {
  return openDatabase(
    inMemoryDatabasePath,
    version: 2,
    onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE plantes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          url TEXT UNIQUE,
          nom_complet TEXT
          ${withPersonalColumns ? ', area TEXT, wish TEXT' : ''}
        )
      ''');
    },
  );
}
