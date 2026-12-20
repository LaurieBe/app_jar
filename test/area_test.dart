import 'package:app_jar/area.dart';
import 'package:app_jar/plant_individual.dart';
import 'package:app_jar/plant_read_repository.dart';
import 'package:app_jar/plant_variety.dart';
import 'package:app_jar/zone.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MyAreaPage with zones', () {
    testWidgets('displays zones grouped by setting', (tester) async {
      const zones = [
        Zone(
          id: 1,
          name: 'Maison — salon',
          description: 'Indoor, pièce de vie',
          setting: 'indoor',
          exposure: ['mi-ombre', 'ombre'],
          isDefault: true,
        ),
        Zone(
          id: 2,
          name: 'Jardin — soleil',
          description: 'Extérieur, ensoleillé',
          setting: 'outdoor',
          exposure: ['soleil'],
          isDefault: true,
        ),
      ];

      await tester.pumpWidget(
        const MaterialApp(
          home: MyAreaPage(
            zones: zones,
            individualsWithZones: [],
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Zones'), findsOneWidget);
      expect(find.text('Indoor'), findsOneWidget);
      expect(find.text('Outdoor'), findsOneWidget);
      expect(find.text('Maison — salon'), findsOneWidget);
      expect(find.text('Jardin — soleil'), findsOneWidget);
      expect(find.text('0 individu(s)'), findsNWidgets(2));
    });

    testWidgets('displays stats row', (tester) async {
      const zones = [
        Zone(
          id: 1,
          name: 'Zone 1',
          setting: 'indoor',
          isDefault: false,
        ),
        Zone(
          id: 2,
          name: 'Zone 2',
          setting: 'outdoor',
          isDefault: false,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: MyAreaPage(
            zones: zones,
            individualsWithZones: const [],
          ),
        ),
      );
      await tester.pump();

      expect(find.text('2'), findsWidgets);
      expect(find.text('zones'), findsOneWidget);
      expect(find.text('plantes'), findsOneWidget);
    });

    testWidgets('shows "Sans zone" section for individuals without zones', (
      tester,
    ) async {
      const variety = PlantVariety(id: 1, name: 'Lavande');
      const individual = PlantIndividual(id: 1, variety: variety);
      const individualWithZones = PlantIndividualWithZones(
        individual: individual,
        zones: [],
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: MyAreaPage(
            zones: [],
            individualsWithZones: [individualWithZones],
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Sans zone'), findsOneWidget);
      expect(find.textContaining('Lavande'), findsWidgets);
    });

    testWidgets('shows empty state when no zones and no individuals', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MyAreaPage(
            zones: [],
            individualsWithZones: [],
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text('Aucune zone renseignée pour vos plantes.'),
        findsOneWidget,
      );
    });

    testWidgets('zone card shows individual count and exposure', (tester) async {
      const zone = Zone(
        id: 1,
        name: 'Serre',
        setting: 'outdoor',
        exposure: ['soleil', 'mi-ombre'],
        isDefault: true,
      );
      const variety = PlantVariety(id: 1, name: 'Tomate');
      const individual = PlantIndividual(id: 1, variety: variety);
      const individualWithZones = PlantIndividualWithZones(
        individual: individual,
        zones: [zone],
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: MyAreaPage(
            zones: [zone],
            individualsWithZones: [individualWithZones],
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Serre'), findsOneWidget);
      expect(find.text('1 individu(s)'), findsOneWidget);
      expect(find.text('soleil, mi-ombre'), findsOneWidget);
    });

    testWidgets('has add button in app bar', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MyAreaPage(
            zones: [],
            individualsWithZones: [],
          ),
        ),
      );
      await tester.pump();

      expect(find.byIcon(Icons.add), findsOneWidget);
    });
  });
}
