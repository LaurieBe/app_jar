import 'package:app_jar/zone.dart';
import 'package:app_jar/zone_picker_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const zones = [
    Zone(id: 1, name: 'Serre', setting: 'outdoor', isDefault: true),
    Zone(id: 2, name: 'Salon', setting: 'indoor', isDefault: true),
  ];

  group('ZonePickerPage', () {
    testWidgets('displays zones and disables confirmation without selection', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: ZonePickerPage(zones: zones)),
      );

      expect(find.text('Associer des zones'), findsOneWidget);
      expect(find.text('Serre'), findsOneWidget);
      expect(find.text('Salon'), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Associer'),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('returns all selected zones on confirmation', (tester) async {
      List<Zone>? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await Navigator.of(context).push<List<Zone>>(
                  MaterialPageRoute(
                    builder: (_) => const ZonePickerPage(zones: zones),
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
      await tester.tap(find.text('Serre'));
      await tester.pump();
      await tester.tap(find.text('Salon'));
      await tester.pump();
      await tester.tap(find.text('Associer 2 zone(s)'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.map((zone) => zone.id), [1, 2]);
    });

    testWidgets('edits initial zones and allows an empty selection', (
      tester,
    ) async {
      List<Zone>? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await Navigator.of(context).push<List<Zone>>(
                  MaterialPageRoute(
                    builder: (_) => const ZonePickerPage(
                      zones: zones,
                      initialSelectedZoneIds: {1},
                    ),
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
      final serreTile = find.ancestor(
        of: find.text('Serre'),
        matching: find.byType(CheckboxListTile),
      );
      expect(tester.widget<CheckboxListTile>(serreTile).value, isTrue);

      await tester.tap(find.text('Serre'));
      await tester.pump();
      final confirm = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Enregistrer'),
      );
      expect(confirm.onPressed, isNotNull);
      await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result, isEmpty);
    });
  });
}
