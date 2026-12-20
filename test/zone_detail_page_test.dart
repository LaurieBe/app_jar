import 'dart:convert';
import 'dart:io';

import 'package:app_jar/plant_individual.dart';
import 'package:app_jar/plant_read_repository.dart';
import 'package:app_jar/plant_variety.dart';
import 'package:app_jar/plantpage.dart';
import 'package:app_jar/zone.dart';
import 'package:app_jar/zone_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
          home: ZoneDetailPage(zone: zone, individuals: []),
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
      final imageRect = tester.getRect(
        find.byKey(const ValueKey('zone-hero-image')),
      );
      final badgeRect = tester.getRect(
        find.byKey(const ValueKey('zone-setting-badge')),
      );
      expect(badgeRect.top, greaterThanOrEqualTo(imageRect.bottom));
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
          home: ZoneDetailPage(zone: zone, individuals: [iwz]),
        ),
      );

      expect(find.text('Individus (1)'), findsOneWidget);
      expect(find.text('Rosier'), findsOneWidget);
      expect(find.text('Mon rosiers'), findsOneWidget);
      expect(find.text('Ajouter un individu'), findsOneWidget);
    });

    testWidgets('opens the plant page when an individual is tapped', (
      tester,
    ) async {
      const zone = Zone(
        id: 1,
        name: 'Salon',
        setting: 'indoor',
        isDefault: true,
      );
      const variety = PlantVariety(
        id: 1,
        name: 'Rosier',
        scientificName: 'Rosa',
      );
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
          home: ZoneDetailPage(zone: zone, individuals: [iwz]),
        ),
      );

      await tester.tap(find.text('Rosier'));
      await tester.pumpAndSettle();

      expect(find.byType(MyPlantPage), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MyPlantPage),
          matching: find.text('Rosa'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('does not duplicate condition dividers for empty rows', (
      tester,
    ) async {
      const zone = Zone(
        id: 1,
        name: 'Serre',
        setting: 'outdoor',
        exposure: ['soleil'],
        soilMoisture: ['sec'],
        hasAutomaticWatering: 0,
        isDefault: true,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneDetailPage(zone: zone, individuals: []),
        ),
      );

      final conditionsCard = find.ancestor(
        of: find.text('Exposition'),
        matching: find.byType(Card),
      );
      expect(conditionsCard, findsOneWidget);
      expect(
        find.descendant(of: conditionsCard, matching: find.byType(Divider)),
        findsNWidgets(2),
      );
    });

    testWidgets('uses one divider before the add individual button', (
      tester,
    ) async {
      const zone = Zone(
        id: 1,
        name: 'Salon',
        setting: 'indoor',
        isDefault: true,
      );
      const variety = PlantVariety(id: 1, name: 'Rosier');
      const individual = PlantIndividual(id: 1, variety: variety);
      const iwz = PlantIndividualWithZones(
        individual: individual,
        zones: [zone],
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneDetailPage(zone: zone, individuals: [iwz]),
        ),
      );

      final individualsCard = find.ancestor(
        of: find.text('Rosier'),
        matching: find.byType(Card),
      );
      expect(individualsCard, findsOneWidget);
      expect(
        find.descendant(of: individualsCard, matching: find.byType(Divider)),
        findsNWidgets(1),
      );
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
          home: ZoneDetailPage(zone: zone, individuals: []),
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
          home: ZoneDetailPage(zone: zone, individuals: []),
        ),
      );

      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      expect(find.byTooltip('Retour'), findsOneWidget);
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
          home: ZoneDetailPage(zone: zone, individuals: []),
        ),
      );

      expect(find.byTooltip('Modifier la zone'), findsOneWidget);
      final backCenter = tester.getCenter(find.byTooltip('Retour'));
      final editCenter = tester.getCenter(find.byTooltip('Modifier la zone'));
      expect(editCenter.dx, greaterThan(backCenter.dx));
      expect(editCenter.dy, backCenter.dy);
    });

    testWidgets('does not show delete button in read-only page', (
      tester,
    ) async {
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
          home: ZoneDetailPage(zone: zone, individuals: []),
        ),
      );

      expect(find.text('Supprimer cette zone'), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
    });

    testWidgets('keeps the zone name visible in a pinned header', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(360, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));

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
          home: ZoneDetailPage(zone: zone, individuals: []),
        ),
      );
      await tester.drag(find.byType(ListView), const Offset(0, -1000));
      await tester.pumpAndSettle();

      expect(find.text('Serre'), findsOneWidget);
      final title = tester.widget<Text>(find.text('Serre'));
      final colors = Theme.of(tester.element(find.text('Serre'))).colorScheme;
      expect(title.style?.color, colors.primary);
      expect(tester.getTopLeft(find.text('Serre')).dy, lessThan(100));
    });

    testWidgets('zone title expands and collapses like the plant header', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const zone = Zone(
        id: 1,
        name:
            'Acer palmatum dissectum Viridis Japanese maple with finely cut foliage',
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
          home: ZoneDetailPage(zone: zone, individuals: []),
        ),
      );

      final header = find.byKey(const ValueKey('zone-title-header'));
      final title = find.byKey(const ValueKey('zone-page-title'));
      expect(tester.getSize(header).height, greaterThan(kToolbarHeight));
      expect(tester.widget<Text>(title).maxLines, greaterThan(1));
      expect(
        tester.renderObject<RenderParagraph>(title).didExceedMaxLines,
        isFalse,
      );

      await tester.drag(find.byType(ListView), const Offset(0, -1000));
      await tester.pumpAndSettle();

      expect(tester.getSize(header).height, kToolbarHeight);
      expect(tester.widget<Text>(title).maxLines, 1);
      expect(find.byTooltip('Retour'), findsOneWidget);
      expect(find.byTooltip('Modifier la zone'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('uses flat plant-style sections and row colors', (
      tester,
    ) async {
      const zone = Zone(
        id: 1,
        name: 'Serre',
        setting: 'outdoor',
        exposure: ['soleil', 'mi-ombre'],
        soilType: ['argileux'],
        isDefault: true,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneDetailPage(zone: zone, individuals: []),
        ),
      );

      final colors = Theme.of(
        tester.element(find.text('Conditions de culture')),
      ).colorScheme;
      expect(
        tester
            .widgetList<Card>(find.byType(Card))
            .every((card) => card.elevation == 0),
        isTrue,
      );
      expect(find.byType(Divider), findsWidgets);
      expect(
        tester.widget<Text>(find.text('Conditions de culture')).style?.color,
        colors.onSurface,
      );
      expect(
        tester.widget<Text>(find.text('Exposition')).style?.color,
        colors.primary,
      );
      expect(
        tester.widget<Text>(find.text('soleil, mi-ombre')).style?.color,
        colors.onSurface,
      );
    });

    testWidgets('reuses a saved image immediately when reopening the page', (
      tester,
    ) async {
      final tempDir = Directory.systemTemp.createTempSync();
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final imageFile = File('${tempDir.path}/zone.png');
      imageFile.writeAsBytesSync(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        ),
      );
      SharedPreferences.setMockInitialValues({
        'zone_image_991': imageFile.path,
      });
      addTearDown(() => SharedPreferences.setMockInitialValues({}));

      const zone = Zone(
        id: 991,
        name: 'Zone image',
        setting: 'outdoor',
        isDefault: false,
      );

      FileImage? heroImage() {
        final container = tester.widget<Container>(
          find.byKey(const ValueKey('zone-hero-image')),
        );
        final decoration = container.decoration! as BoxDecoration;
        final image = decoration.image?.image;
        return image is FileImage ? image : null;
      }

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneDetailPage(zone: zone, individuals: []),
        ),
      );
      await tester.pumpAndSettle();
      expect(heroImage(), isNotNull);

      await tester.pumpWidget(
        const MaterialApp(
          home: ZoneDetailPage(
            key: ValueKey('reopened-zone'),
            zone: zone,
            individuals: [],
          ),
        ),
      );

      expect(heroImage(), isNotNull);
    });
  });
}
