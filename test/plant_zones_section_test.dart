import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_zones_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('PlantZonesSection', () {
    testWidgets('selects the only individual and displays its zones', (
      tester,
    ) async {
      final fixture = await _createFixture(
        tester,
        individualCount: 1,
        zoneCount: 1,
        links: [
          [0, 0],
        ],
      );
      addTearDown(() => tester.runAsync(() => fixture.db.close()));

      await _pumpSection(tester, fixture);
      await _expandSection(tester);

      expect(find.text('Serre'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('plant-individual-selector')),
        findsNothing,
      );
      expect(find.byTooltip('Retirer de la zone'), findsOneWidget);
    });

    testWidgets('requires explicit individual selection before zone actions', (
      tester,
    ) async {
      final fixture = await _createFixture(
        tester,
        individualCount: 2,
        zoneCount: 2,
        links: [
          [0, 0],
          [1, 1],
        ],
      );
      addTearDown(() => tester.runAsync(() => fixture.db.close()));

      await _pumpSection(tester, fixture);
      await _expandSection(tester);

      expect(find.text('Serre'), findsNothing);
      expect(find.text('Jardin'), findsNothing);
      expect(find.text('Ajouter une zone'), findsNothing);
      expect(
        find.byKey(const ValueKey('plant-individual-selector')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('plant-individual-selector')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rosier #${fixture.individualIds[1]}'));
      await tester.pumpAndSettle();

      expect(find.text('Jardin'), findsOneWidget);
      expect(find.text('Serre'), findsNothing);
    });

    testWidgets('retries loading after a transient error', (tester) async {
      final fixture = await _createFixture(
        tester,
        individualCount: 1,
        zoneCount: 0,
      );
      addTearDown(() => tester.runAsync(() => fixture.db.close()));
      await tester.runAsync(() => fixture.db.execute('DROP TABLE zones'));

      await _pumpSection(tester, fixture);
      await _expandSection(tester);

      expect(find.text('Impossible de charger les zones.'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);

      await tester.runAsync(() async {
        await _recreateZonesTable(fixture.db);
        final zoneId = await _insertZone(fixture.db, 'Serre');
        await _link(fixture.db, fixture.individualIds.single, zoneId);
      });
      await tester.tap(find.text('Réessayer'));
      await _waitFor(tester, () => find.text('Serre').evaluate().isNotEmpty);

      expect(find.text('Serre'), findsOneWidget);
    });

    testWidgets('adds multiple zones and persists every link', (tester) async {
      final fixture = await _createFixture(
        tester,
        individualCount: 1,
        zoneCount: 2,
      );
      addTearDown(() => tester.runAsync(() => fixture.db.close()));
      var changedCount = 0;

      await _pumpSection(tester, fixture, onChanged: () => changedCount++);
      await _expandSection(tester);
      await tester.tap(find.text('Ajouter une zone'));
      await tester.pumpAndSettle();

      expect(find.text('Associer des zones'), findsOneWidget);
      await tester.tap(find.text('Serre'));
      await tester.pump();
      await tester.tap(find.text('Jardin'));
      await tester.pump();
      await tester.tap(find.text('Associer 2 zone(s)'));
      await _waitFor(tester, () => changedCount > 0);

      final links = (await tester.runAsync(
        () => fixture.db.query('plant_individual_zones'),
      ))!;
      expect(links, hasLength(2));
      expect(
        links.map((link) => link['zone_id']).toSet(),
        fixture.zoneIds.toSet(),
      );
      expect(changedCount, greaterThan(0));
      expect(find.text('Serre'), findsOneWidget);
      expect(find.text('Jardin'), findsOneWidget);
    });

    testWidgets('removes a zone and persists the disassociation', (
      tester,
    ) async {
      final fixture = await _createFixture(
        tester,
        individualCount: 1,
        zoneCount: 1,
        links: [
          [0, 0],
        ],
      );
      addTearDown(() => tester.runAsync(() => fixture.db.close()));
      var changedCount = 0;

      await _pumpSection(tester, fixture, onChanged: () => changedCount++);
      await _expandSection(tester);
      await tester.tap(find.byTooltip('Retirer de la zone'));
      await _waitFor(tester, () => changedCount == 1);

      final links = (await tester.runAsync(
        () => fixture.db.query('plant_individual_zones'),
      ))!;
      expect(links, isEmpty);
      expect(changedCount, 1);
      expect(find.text('Serre'), findsNothing);
    });
  });
}

typedef _Fixture = ({Database db, List<int> individualIds, List<int> zoneIds});

Future<_Fixture> _createFixture(
  WidgetTester tester, {
  required int individualCount,
  required int zoneCount,
  List<List<int>>? links,
}) async {
  final fixture = await tester.runAsync(() async {
    final db = await _createDatabase();
    final varietyId = await _insertVariety(db, 'rosier');
    final individualIds = <int>[
      for (var i = 0; i < individualCount; i++)
        await _insertIndividual(db, varietyId),
    ];
    final zoneIds = <int>[
      for (final name in ['Serre', 'Jardin'].take(zoneCount))
        await _insertZone(db, name),
    ];
    for (final link in links ?? const []) {
      await _link(db, individualIds[link[0]], zoneIds[link[1]]);
    }
    return (db: db, individualIds: individualIds, zoneIds: zoneIds);
  });
  return fixture!;
}

Future<void> _pumpSection(
  WidgetTester tester,
  _Fixture fixture, {
  VoidCallback? onChanged,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: PlantZonesSection(
            plant: const Plant(
              name: 'Rosier',
              sourceUrl: 'https://example.test/rosier',
            ),
            database: fixture.db,
            onChanged: onChanged,
          ),
        ),
      ),
    ),
  );
}

Future<void> _expandSection(WidgetTester tester) async {
  await tester.tap(find.text('Zones'));
  await tester.pump();
  await _waitFor(
    tester,
    () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
  );
}

Future<void> _waitFor(WidgetTester tester, bool Function() condition) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
    if (condition()) {
      await tester.pumpAndSettle();
      return;
    }
  }
  fail('Condition non atteinte après les attentes SQLite.');
}

Future<Database> _createDatabase() async {
  return openDatabase(
    inMemoryDatabasePath,
    version: 1,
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

Future<void> _recreateZonesTable(Database db) async {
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
}

Future<int> _insertVariety(Database db, String key) async {
  return db.insert('plantes', {
    'url': 'https://example.test/$key',
    'nom_complet': 'Rosier',
  });
}

Future<int> _insertIndividual(Database db, int varietyId) async {
  return db.insert('plant_individuals', {'variety_id': varietyId});
}

Future<int> _insertZone(Database db, String name) async {
  return db.insert('zones', {
    'name': name,
    'setting': 'outdoor',
    'is_default': 0,
  });
}

Future<void> _link(Database db, int individualId, int zoneId) async {
  await db.insert('plant_individual_zones', {
    'individual_id': individualId,
    'zone_id': zoneId,
  });
}
