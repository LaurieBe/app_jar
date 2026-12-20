import 'package:app_jar/individual_picker_page.dart';
import 'package:app_jar/plant_individual.dart';
import 'package:app_jar/plant_read_repository.dart';
import 'package:app_jar/plant_variety.dart';
import 'package:app_jar/zone.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

PlantIndividualWithZones _makeIwz(int id, String name, {String? wish}) {
  final variety = PlantVariety(id: id, name: name);
  final individual = PlantIndividual(id: id, variety: variety, wish: wish);
  return PlantIndividualWithZones(individual: individual, zones: const []);
}

void main() {
  group('IndividualPickerPage', () {
    testWidgets('displays search bar and individual list', (tester) async {
      final individuals = [
        _makeIwz(1, 'Abelia'),
        _makeIwz(2, 'Monstera'),
        _makeIwz(3, 'Rosier'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: IndividualPickerPage(individuals: individuals),
        ),
      );

      expect(find.text('Ajouter des individu(s)'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Abelia'), findsOneWidget);
      expect(find.text('Monstera'), findsOneWidget);
      expect(find.text('Rosier'), findsOneWidget);
      expect(find.text('Ajouter des plantes'), findsOneWidget);
    });

    testWidgets('filters list when searching', (tester) async {
      final individuals = [
        _makeIwz(1, 'Abelia'),
        _makeIwz(2, 'Monstera'),
        _makeIwz(3, 'Rosier'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: IndividualPickerPage(individuals: individuals),
        ),
      );

      await tester.enterText(find.byType(TextField), 'abe');
      await tester.pump();

      expect(find.text('Abelia'), findsOneWidget);
      expect(find.text('Monstera'), findsNothing);
      expect(find.text('Rosier'), findsNothing);
    });

    testWidgets('allows selecting multiple individuals across searches', (
      tester,
    ) async {
      final individuals = [
        _makeIwz(1, 'Abelia'),
        _makeIwz(2, 'Monstera'),
        _makeIwz(3, 'Rosier'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: IndividualPickerPage(individuals: individuals),
        ),
      );

      // Search "abe" and select Abelia
      await tester.enterText(find.byType(TextField), 'abe');
      await tester.pump();
      await tester.tap(find.text('Abelia'));
      await tester.pump();

      // Clear search and search "mon"
      await tester.enterText(find.byType(TextField), 'mon');
      await tester.pump();
      await tester.tap(find.text('Monstera'));
      await tester.pump();

      // Button should show "Ajouter 2 plante(s)"
      expect(find.text('Ajouter 2 plante(s)'), findsOneWidget);
    });

    testWidgets('button is disabled when no selection', (tester) async {
      final individuals = [_makeIwz(1, 'Abelia')];

      await tester.pumpWidget(
        MaterialApp(
          home: IndividualPickerPage(individuals: individuals),
        ),
      );

      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Ajouter des plantes'),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('shows selected count indicator', (tester) async {
      final individuals = [_makeIwz(1, 'Abelia'), _makeIwz(2, 'Monstera')];

      await tester.pumpWidget(
        MaterialApp(
          home: IndividualPickerPage(individuals: individuals),
        ),
      );

      await tester.tap(find.text('Abelia'));
      await tester.pump();

      expect(find.text('1 sélectionnée(s)'), findsOneWidget);
    });

    testWidgets('returns selected individuals on confirm', (tester) async {
      final individuals = [_makeIwz(1, 'Abelia'), _makeIwz(2, 'Monstera')];
      List<PlantIndividualWithZones>? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        IndividualPickerPage(individuals: individuals),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Abelia'));
      await tester.pump();
      await tester.tap(find.text('Monstera'));
      await tester.pump();

      await tester.tap(find.text('Ajouter 2 plante(s)'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.length, 2);
      expect(result!.map((e) => e.individual.id), [1, 2]);
    });
  });
}
