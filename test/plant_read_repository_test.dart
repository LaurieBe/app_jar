import 'package:app_jar/plant_read_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test(
    'loads varieties and individuals with their SQLite identities',
    () async {
      final db = await _createDatabase();
      addTearDown(() => db.close());
      final varietyId = await db.insert('plantes', {
        'url': 'https://example.test/rosier',
        'nom_complet': 'Rosier',
        'hauteur_min_m': 1.2,
        'rusticite_celsius': -18.5,
      });
      final firstIndividualId = await db.insert('plant_individuals', {
        'variety_id': varietyId,
        'area': 'Salon',
        'wish': 'First wish',
      });
      final secondIndividualId = await db.insert('plant_individuals', {
        'variety_id': varietyId,
        'area': 'Serre',
        'wish': 'Second wish',
      });
      final repository = PlantReadRepository(db);

      final varieties = await repository.loadVarieties();
      final individuals = await repository.loadIndividuals();

      expect(varieties, hasLength(1));
      expect(varieties.single.id, varietyId);
      expect(varieties.single.name, 'Rosier');
      expect(varieties.single.heightMinimumMeters, 1.2);
      expect(individuals, hasLength(2));
      expect(individuals.map((individual) => individual.id), [
        firstIndividualId,
        secondIndividualId,
      ]);
      expect(individuals.map((individual) => individual.variety.id), [
        varietyId,
        varietyId,
      ]);
      expect(individuals.map((individual) => individual.area), [
        'Salon',
        'Serre',
      ]);
    },
  );

  test('loads an empty list when there are no individuals', () async {
    final db = await _createDatabase();
    addTearDown(() => db.close());
    await db.insert('plantes', {
      'url': 'https://example.test/rosier',
      'nom_complet': 'Rosier',
    });
    final repository = PlantReadRepository(db);

    expect(await repository.loadIndividuals(), isEmpty);
  });
}

Future<Database> _createDatabase() async {
  return openDatabase(
    inMemoryDatabasePath,
    version: 3,
    onCreate: (db, version) async {
      await db.execute('''
        CREATE TABLE plantes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          url TEXT UNIQUE,
          nom_complet TEXT,
          hauteur_min_m REAL,
          rusticite_celsius REAL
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
