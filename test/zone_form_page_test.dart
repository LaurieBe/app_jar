import 'package:app_jar/zone.dart';
import 'package:app_jar/zone_form_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ZoneFormPage', () {
    testWidgets('displays create form when no zone provided', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneFormPage(),
        ),
      );

      expect(find.text('Nouvelle zone'), findsOneWidget);
      expect(find.text('Nom de la zone'), findsOneWidget);
      expect(find.text('Description'), findsOneWidget);
      expect(find.text('Type de zone'), findsOneWidget);
      expect(find.text('Exposition'), findsOneWidget);
      expect(find.text('Type de sol'), findsOneWidget);
      expect(find.text('pH du sol'), findsOneWidget);
      expect(find.text('Humidité du sol'), findsOneWidget);
      expect(find.text('Arrosage automatique'), findsOneWidget);
      expect(find.text('Créer la zone'), findsOneWidget);
    });

    testWidgets('displays edit form when zone provided', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const zone = Zone(
        id: 1,
        name: 'Ma Serre',
        description: 'Ma serre perso',
        setting: 'outdoor',
        exposure: ['soleil'],
        isDefault: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ZoneFormPage(zone: zone),
        ),
      );

      expect(find.text('Modifier la zone'), findsOneWidget);
      expect(find.text('Ma Serre'), findsOneWidget);
      expect(find.text('Ma serre perso'), findsOneWidget);
      expect(find.text('Enregistrer'), findsOneWidget);
    });

    testWidgets('validates required name field', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneFormPage(),
        ),
      );

      // Try to save without name
      await tester.tap(find.text('Créer la zone'));
      await tester.pump();

      expect(find.text('Le nom est requis'), findsOneWidget);
    });

    testWidgets('has setting dropdown', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneFormPage(),
        ),
      );

      // The dropdown shows the current value (default: Outdoor)
      expect(find.text('Type de zone'), findsOneWidget);
      expect(find.text('Outdoor'), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
    });

    testWidgets('has exposure filter chips', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneFormPage(),
        ),
      );

      expect(find.text('soleil'), findsOneWidget);
      expect(find.text('mi-ombre'), findsOneWidget);
      expect(find.text('ombre'), findsOneWidget);
    });
  });
}
