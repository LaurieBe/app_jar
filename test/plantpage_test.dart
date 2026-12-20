import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_data.dart';
import 'package:app_jar/plantpage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the flower scent in the flowering section', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final scentedPlant = PlantDataNormalizer.normalize(
      const Plant(name: 'Rosier', flowerScent: 'Parfumé'),
    );
    final unscentedPlant = PlantDataNormalizer.normalize(
      const Plant(name: 'Lavande'),
    );

    await tester.pumpWidget(
      MaterialApp(home: MyPlantPage(plantList: [scentedPlant], index: 0)),
    );

    expect(find.text('Parfum'), findsOneWidget);
    expect(find.text('Parfumé'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(home: MyPlantPage(plantList: [unscentedPlant], index: 0)),
    );

    expect(find.text('Parfum'), findsNothing);
  });

  testWidgets('plant details show grouped information above the system inset', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final plant = PlantDataNormalizer.normalize(
      const Plant(
        name: 'Rosier',
        scientificName: 'Rosa',
        heightDescription: '1,2 m',
        width: '0,75 m',
        growth: 'Modérée',
        hardiness: "Jusqu'à -18°C (zone USDA 7a)",
        floweringPeriod: 'Juin à Août',
        pruningPeriod: 'Mars à Avril',
        area: 'Terrasse',
        type: 'Arbuste',
        comment: 'Une plante adaptée au jardin.',
        exposure: 'Soleil',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            padding: EdgeInsets.only(bottom: 24),
            viewPadding: EdgeInsets.only(bottom: 24),
          ),
          child: MyPlantPage(plantList: [plant], index: 0),
        ),
      ),
    );

    expect(find.text('Mes plantes'), findsNothing);
    expect(find.byTooltip('Retour'), findsOneWidget);
    expect(find.byKey(const ValueKey('plant-page-title')), findsOneWidget);
    expect(find.text('Rosier'), findsOneWidget);
    expect(find.text('Rosa'), findsOneWidget);
    expect(find.text('Nom scientifique'), findsOneWidget);
    expect(
      find.ancestor(of: find.text('Rosa'), matching: find.byType(Card)),
      findsOneWidget,
    );
    expect(find.text('Terrasse'), findsOneWidget);
    expect(find.text('Taille'), findsOneWidget);
    expect(find.text('1,2 m x 75 cm'), findsOneWidget);
    expect(find.text('Croissance'), findsNothing);
    expect(find.text('Rusticité'), findsOneWidget);
    expect(find.text('-18°C'), findsOneWidget);
    expect(find.text('Exposition'), findsOneWidget);
    expect(find.text('Soleil'), findsOneWidget);
    expect(find.text('Période de floraison'), findsOneWidget);
    expect(find.text('Juin à Août'), findsOneWidget);
    final metricRects = [
      tester.getRect(find.byKey(const ValueKey('plant-metric-Taille'))),
      tester.getRect(find.byKey(const ValueKey('plant-metric-Rusticité'))),
      tester.getRect(find.byKey(const ValueKey('plant-metric-Exposition'))),
    ];
    expect(metricRects.map((rect) => rect.height).toSet(), hasLength(1));
    final metricLabelTops = [
      tester.getTopLeft(find.text('Taille')).dy,
      tester.getTopLeft(find.text('Rusticité')).dy,
      tester.getTopLeft(find.text('Exposition')).dy,
    ];
    expect(metricLabelTops.toSet(), hasLength(1));
    final floweringHeader = find.byKey(
      const ValueKey('flowering-period-header'),
    );
    expect(
      find.descendant(
        of: floweringHeader,
        matching: find.text('Période de floraison'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: floweringHeader, matching: find.text('Juin à Août')),
      findsOneWidget,
    );
    final june = find.byKey(const ValueKey('flowering-month-6'));
    final september = find.byKey(const ValueKey('flowering-month-9'));
    final colors = Theme.of(tester.element(june)).colorScheme;
    expect(
      (tester.widget<Container>(june).decoration! as BoxDecoration).color,
      colors.primary,
    );
    expect(
      (tester.widget<Container>(september).decoration! as BoxDecoration).color,
      colors.surfaceContainerHigh,
    );
    expect(find.text('Période de taille'), findsOneWidget);
    expect(find.text('Mars à Avril'), findsOneWidget);
    final marchPruning = find.byKey(const ValueKey('pruning-month-3'));
    final junePruning = find.byKey(const ValueKey('pruning-month-6'));
    expect(
      (tester.widget<Container>(marchPruning).decoration! as BoxDecoration)
          .color,
      colors.primary,
    );
    expect(
      (tester.widget<Container>(junePruning).decoration! as BoxDecoration)
          .color,
      colors.surfaceContainerHigh,
    );
    expect(
      tester.getBottomRight(find.byKey(const ValueKey('pruning-month-3'))).dy,
      greaterThan(
        tester
            .getBottomRight(find.byKey(const ValueKey('flowering-month-6')))
            .dy,
      ),
    );
    expect(find.text('Description'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final viewport = tester.getRect(find.byType(CustomScrollView));
    expect(viewport.bottom, 776);
  });

  testWidgets('plant title expands in the header and collapses on scroll', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const plantName =
        'Acer palmatum dissectum Viridis Japanese maple with finely cut foliage';
    final plant = Plant(
      name: plantName,
      comment: List.filled(30, 'A long description of this maple').join(' '),
    );

    await tester.pumpWidget(
      MaterialApp(home: MyPlantPage(plantList: [plant], index: 0)),
    );

    final header = find.byKey(const ValueKey('plant-title-header'));
    final title = find.byKey(const ValueKey('plant-page-title'));
    expect(tester.getSize(header).height, greaterThan(kToolbarHeight));
    expect(tester.widget<Text>(title).maxLines, greaterThan(1));
    expect(
      tester.renderObject<RenderParagraph>(title).didExceedMaxLines,
      isFalse,
    );

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1000));
    await tester.pumpAndSettle();

    expect(tester.getSize(header).height, kToolbarHeight);
    expect(tester.widget<Text>(title).maxLines, 1);
    expect(find.byTooltip('Retour'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('plant deletion is available at the bottom and can be canceled', (
    tester,
  ) async {
    const plant = Plant(
      name: 'Rosier',
      sourceUrl: 'https://example.com/rosier',
    );

    await tester.pumpWidget(
      MaterialApp(home: MyPlantPage(plantList: [plant], index: 0)),
    );

    final deleteButton = find.byKey(const ValueKey('delete-plant-button'));
    expect(deleteButton, findsOneWidget);

    await tester.ensureVisible(deleteButton);
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();

    expect(
      find.text('« Rosier » sera retirée de votre liste.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    expect(deleteButton, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long plant fields are fully shown without duplicate pruning', (
    tester,
  ) async {
    const soil =
        'Argilo-limoneux (riche et léger), caillouteux (pauvre et filtrant), '
        'calcaire (pauvre en humus), et bien drainé.';
    const pruning =
        'En fin d’hiver, entre février et mars et avant la reprise de la '
        'végétation, taillez les branches.';
    final plant = PlantDataNormalizer.normalize(
      const Plant(
        name: 'Albizia',
        soil: soil,
        pruning: pruning,
        pruningDescription: pruning,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: MyPlantPage(plantList: [plant], index: 0)),
    );

    final soilValue = find.text(soil);
    await tester.ensureVisible(soilValue);
    expect(
      tester.renderObject<RenderParagraph>(soilValue).didExceedMaxLines,
      isFalse,
    );
    expect(find.text('Taille'), findsNothing);
    expect(find.text('Conseils de taille'), findsOneWidget);
    expect(find.text(pruning), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pruning advice shows short value with full-width description', (
    tester,
  ) async {
    const pruning = 'Taille conseillée 1 fois par an';
    const pruningDescription =
        'En fin d’hiver, entre février et mars et avant la reprise de la '
        'végétation, taillez les branches.';
    final plant = PlantDataNormalizer.normalize(
      const Plant(
        name: 'Albizia',
        pruning: pruning,
        pruningDescription: pruningDescription,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: MyPlantPage(plantList: [plant], index: 0)),
    );

    expect(find.text('Conseils de taille'), findsOneWidget);
    expect(find.text(pruning), findsOneWidget);
    final description = find.text(pruningDescription);
    await tester.ensureVisible(description);
    expect(
      tester.renderObject<RenderParagraph>(description).didExceedMaxLines,
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('details section is collapsible with clickable source', (
    tester,
  ) async {
    const plant = Plant(
      name: 'Rosier',
      sourceUrl: 'https://example.com/rosier',
      imageUrl: 'https://example.com/rosier.jpg',
    );

    await tester.pumpWidget(
      MaterialApp(home: MyPlantPage(plantList: [plant], index: 0)),
    );

    expect(find.text('Détails'), findsOneWidget);
    expect(find.text('Ma plante'), findsNothing);
    expect(find.text('URL de l’image'), findsNothing);
    expect(find.textContaining('rosier.jpg'), findsNothing);
    expect(find.text('Source'), findsNothing);

    await tester.tap(find.text('Détails'));
    await tester.pumpAndSettle();

    expect(find.text('Source'), findsOneWidget);
    expect(find.text('https://example.com/rosier'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows zone association row only with a stable plant identity', (
    tester,
  ) async {
    const savedPlant = Plant(
      name: 'Rosier',
      sourceUrl: 'https://example.test/rosier',
    );

    await tester.pumpWidget(
      MaterialApp(home: MyPlantPage(plantList: [savedPlant], index: 0)),
    );
    expect(find.text('Zone associée'), findsOneWidget);
    expect(find.text('Zones'), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: MyPlantPage(plantList: [const Plant(name: 'Rosier')], index: 0),
      ),
    );
    expect(find.text('Zone associée'), findsNothing);
  });
}
