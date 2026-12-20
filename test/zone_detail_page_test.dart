import 'package:app_jar/plant_individual.dart';
import 'package:app_jar/plant_read_repository.dart';
import 'package:app_jar/plant_variety.dart';
import 'package:app_jar/zone.dart';
import 'package:app_jar/zone_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ZoneDetailPage', () {
    testWidgets('displays zone name, setting badge and description', (
      tester,
    ) async {
      const zone = Zone(
        id: 1,
        name: 'Serre',
        description: 'Serre chauffée',
        setting: 'outdoor',
        exposure: ['soleil', 'mi-ombre'],
        soilType: ['argileux'],
        soilPh: ['neutre'],
        soilMoisture: ['frais'],
        hasAutomaticWatering: 1,
        isDefault: true,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneDetailPage(
            zone: zone,
            individuals: [],
          ),
        ),
      );

      expect(find.text('Serre'), findsOneWidget);
      expect(find.text('outdoor'), findsOneWidget);
      expect(find.text('Serre chauffée'), findsOneWidget);
      expect(find.text('Conditions de culture'), findsOneWidget);
      expect(find.text('Exposition'), findsOneWidget);
      expect(find.text('soleil, mi-ombre'), findsOneWidget);
      expect(find.text('Type de sol'), findsOneWidget);
      expect(find.text('argileux'), findsOneWidget);
      expect(find.text('pH du sol'), findsOneWidget);
      expect(find.text('neutre'), findsOneWidget);
      expect(find.text('Humidité'), findsOneWidget);
      expect(find.text('frais'), findsOneWidget);
      expect(find.text('Arrosage auto'), findsOneWidget);
      expect(find.text('Oui'), findsOneWidget);
    });

    testWidgets('displays individuals list', (tester) async {
      const zone = Zone(
        id: 1,
        name: 'Salon',
        setting: 'indoor',
        isDefault: true,
      );
      const variety = PlantVariety(id: 1, name: 'Rosier');
      const individual = PlantIndividual(
        id: 1,
        variety: variety,
        wish: 'Mon rosiers',
      );
      const iwz = PlantIndividualWithZones(
        individual: individual,
        zones: [zone],
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneDetailPage(
            zone: zone,
            individuals: [iwz],
          ),
        ),
      );

      expect(find.text('Individus (1)'), findsOneWidget);
      expect(find.text('Rosier'), findsOneWidget);
      expect(find.text('Mon rosiers'), findsOneWidget);
      expect(find.text('Ajouter un individu'), findsOneWidget);
    });

    testWidgets('shows empty message when no individuals', (tester) async {
      const zone = Zone(
        id: 1,
        name: 'Zone vide',
        setting: 'outdoor',
        isDefault: false,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneDetailPage(
            zone: zone,
            individuals: [],
          ),
        ),
      );

      expect(find.text('Individus (0)'), findsOneWidget);
      expect(find.text('Aucun individu dans cette zone.'), findsOneWidget);
    });

    testWidgets('has back button', (tester) async {
      const zone = Zone(
        id: 1,
        name: 'Test',
        setting: 'indoor',
        isDefault: false,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneDetailPage(
            zone: zone,
            individuals: [],
          ),
        ),
      );

      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    testWidgets('has edit button in app bar', (tester) async {
      const zone = Zone(
        id: 1,
        name: 'Test',
        setting: 'indoor',
        isDefault: false,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneDetailPage(
            zone: zone,
            individuals: [],
          ),
        ),
      );

      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    });

    testWidgets('has delete button at the bottom', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const zone = Zone(
        id: 1,
        name: 'Test',
        setting: 'indoor',
        isDefault: false,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneDetailPage(
            zone: zone,
            individuals: [],
          ),
        ),
      );

      expect(find.text('Supprimer cette zone'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    });
  });
}
