import 'dart:convert';

import 'package:app_jar/app_theme.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_data.dart';
import 'package:app_jar/plant_scraper_api.dart';
import 'package:app_jar/plantlistpage.dart';
import 'package:app_jar/widgets/app_filter_chip.dart';
import 'package:app_jar/widgets/split_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('plant list app bar scrolls away, search bar stays pinned', (
    tester,
  ) async {
    final plants = List.generate(30, (index) => Plant(name: 'Plant $index'));
    await tester.pumpWidget(
      MaterialApp(home: PlantListPage(plantList: plants)),
    );

    final appBar = tester.widget<SliverAppBar>(find.byType(SliverAppBar));
    expect(appBar.pinned, isFalse);
    expect(appBar.floating, isFalse);
    expect(appBar.snap, isFalse);
    expect(find.text('Mes plantes'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();

    expect(find.text('Mes plantes'), findsNothing);
    expect(
      tester.getTopLeft(find.byType(SearchBar)).dy,
      greaterThanOrEqualTo(0),
    );
  });

  testWidgets('pinned search bar clears the status bar when scrolled', (
    tester,
  ) async {
    final plants = List.generate(30, (index) => Plant(name: 'Plant $index'));
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(padding: EdgeInsets.only(top: 40)),
          child: PlantListPage(plantList: plants),
        ),
      ),
    );

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();

    expect(find.text('Mes plantes'), findsNothing);
    expect(
      tester.getTopLeft(find.byType(SearchBar)).dy,
      greaterThanOrEqualTo(40),
    );
  });

  testWidgets('plant-list header fits a narrow phone screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: PlantListPage(
          plantList: [Plant(name: 'Rose', exposure: 'Soleil')],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(SearchBar), findsOneWidget);
    expect(find.byTooltip('Filtres'), findsOneWidget);
    expect(find.byTooltip('Trier les plantes'), findsOneWidget);
    final sortButton = tester.widget<SplitButton<Object?>>(
      find.byWidgetPredicate((widget) => widget is SplitButton<Object?>),
    );
    expect(sortButton.size, SplitButtonSize.small);
  });

  testWidgets('plant tiles show photos or a themed plant placeholder', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const PlantListPage(
          plantList: [
            Plant(
              name: 'Monstera',
              area: 'Séjour',
              imageUrl: 'https://example.test/monstera.jpg',
            ),
            Plant(
              name: 'Hosta',
              floweringPeriod: 'Juin à Août',
              hardinessLabel: 'Rustique (-20°C)',
            ),
          ],
        ),
      ),
    );

    final photoThumbnail = find.byKey(
      const ValueKey('plant-list-thumbnail-Monstera'),
    );
    expect(
      find.descendant(of: photoThumbnail, matching: find.byType(Image)),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('plant-list-title-Monstera')))
          .maxLines,
      2,
    );

    final placeholderThumbnail = find.byKey(
      const ValueKey('plant-list-thumbnail-Hosta'),
    );
    final plantIcon = find.descendant(
      of: placeholderThumbnail,
      matching: find.byIcon(Icons.eco_outlined),
    );
    expect(plantIcon, findsOneWidget);
    expect(
      tester.widget<Icon>(plantIcon).color,
      AppTheme.light.colorScheme.primary,
    );
    expect(find.text('Séjour'), findsOneWidget);
    expect(find.text('Monstera deliciosa'), findsNothing);
    expect(find.text('Juin à Août'), findsNothing);
    expect(
      find.byKey(const ValueKey('plant-flowering-bars-Hosta')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('plant-flowering-bars-Monstera')),
      findsNothing,
    );
    final juneBar = tester.widget<Container>(
      find.byKey(const ValueKey('flowering-month-6')),
    );
    final novemberBar = tester.widget<Container>(
      find.byKey(const ValueKey('flowering-month-11')),
    );
    final listColors = Theme.of(
      tester.element(find.byKey(const ValueKey('flowering-month-6'))),
    ).colorScheme;
    expect((juneBar.decoration! as BoxDecoration).color, listColors.primary);
    expect(
      (novemberBar.decoration! as BoxDecoration).color,
      listColors.surfaceContainerHigh,
    );
    expect(find.text('Rustique (-20°C)'), findsOneWidget);
    final monsteraTrailing = tester
        .widget<KeyedSubtree>(
          find.byKey(const ValueKey('plant-list-trailing-Monstera')),
        )
        .child;
    expect(tester.getSize(find.byWidget(monsteraTrailing)).width, 56.0);
    expect(
      find.descendant(
        of: find.byWidget(monsteraTrailing),
        matching: find.text('Rustique (-20°C)'),
      ),
      findsNothing,
    );
    final hostaTrailing = tester
        .widget<KeyedSubtree>(
          find.byKey(const ValueKey('plant-list-trailing-Hosta')),
        )
        .child;
    expect(tester.getSize(find.byWidget(hostaTrailing)).width, 56.0);
    expect(
      find.descendant(
        of: find.byWidget(hostaTrailing),
        matching: find.text('Rustique (-20°C)'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('returning from a plant detail does not restore search focus', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PlantListPage(
          plantList: [
            Plant(
              name: 'Rose',
              scientificName: 'Rosa',
              exposure: 'Soleil',
              type: 'Arbuste',
            ),
          ],
        ),
      ),
    );

    final searchBar = tester.widget<SearchBar>(find.byType(SearchBar));
    final focusNode = searchBar.focusNode!;
    final searchField = find.descendant(
      of: find.byType(SearchBar),
      matching: find.byType(TextField),
    );
    await tester.tap(searchField);
    await tester.enterText(searchField, 'Rose');
    await tester.pumpAndSettle();

    expect(focusNode.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);

    final roseTile = find.byKey(const ValueKey('plant-list-title-Rose'));
    await tester.tap(roseTile);
    await tester.pumpAndSettle();

    expect(find.text('Arbuste'), findsOneWidget);
    expect(focusNode.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.tap(find.text('Mes plantes'));
    await tester.pumpAndSettle();

    expect(focusNode.hasFocus, isFalse);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('search filters inline and opens online search on request', (
    tester,
  ) async {
    final api = PlantScraperApi(
      baseUri: Uri.parse('http://127.0.0.1:8765'),
      client: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/search');
        expect(request.url.queryParameters['q'], 'orchid');
        return http.Response(
          jsonEncode({
            'search_id': 'search-123',
            'status': 'completed',
            'phase': 'completed',
            'completed': 1,
            'total': 1,
            'estimated_seconds': 1,
            'results': [
              {'id': 0, 'name': 'Orchidée du catalogue'},
            ],
          }),
          202,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: PlantListPage(
          plantList: const [Plant(name: 'Rose', scientificName: 'Rosa')],
          scraperApi: api,
        ),
      ),
    );

    expect(find.text('Mes plantes'), findsOneWidget);
    final searchField = find.descendant(
      of: find.byType(SearchBar),
      matching: find.byType(TextField),
    );
    await tester.enterText(searchField, 'Rose');
    await tester.pumpAndSettle();
    expect(
      tester.widget<SliverAppBar>(find.byType(SliverAppBar)).expandedHeight,
      kToolbarHeight,
    );
    expect(_visiblePlantNames(tester), ['Rose']);
    final onlineSearchButton = find.text('Lancer une recherche en ligne');
    expect(onlineSearchButton, findsOneWidget);
    final roseTile = find.byKey(const ValueKey('plant-list-title-Rose'));
    expect(
      tester.getTopLeft(onlineSearchButton).dy,
      greaterThan(tester.getBottomLeft(roseTile).dy),
    );

    await tester.enterText(searchField, 'orchid');
    await tester.pumpAndSettle();
    expect(_visiblePlantNames(tester), isEmpty);
    expect(
      find.text('Aucune plante ne correspond à la recherche.'),
      findsOneWidget,
    );
    expect(find.text('Lancer une recherche en ligne'), findsOneWidget);

    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.byType(SearchBar), findsOneWidget);
    expect(find.byTooltip('Retour'), findsNothing);
    expect(
      find.text('Aucune plante ne correspond à la recherche.'),
      findsOneWidget,
    );
    expect(find.text('Lancer une recherche en ligne'), findsOneWidget);

    await tester.tap(find.text('Lancer une recherche en ligne'));
    for (
      var attempt = 0;
      attempt < 10 && find.text('Orchidée du catalogue').evaluate().isEmpty;
      attempt++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
    expect(find.text('Recherche en ligne'), findsOneWidget);
    expect(find.text('Orchidée du catalogue'), findsOneWidget);
    expect(find.byType(SearchBar), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(SearchBar), findsOneWidget);

    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();

    expect(find.text('Filtres'), findsOneWidget);
  });

  testWidgets('quick chips filter tender, flowering and pruning plants', (
    tester,
  ) async {
    final plants = [
      PlantDataNormalizer.normalize(
        const Plant(
          name: 'Oleander',
          exposure: 'Soleil',
          hardiness: "Jusqu'à -2°C (zone USDA 9b)",
          floweringPeriod: 'Juin à Août',
        ),
      ),
      PlantDataNormalizer.normalize(
        const Plant(
          name: 'Rose',
          exposure: 'Soleil',
          persistence: 'Persistant',
          hardiness: "Jusqu'à -15°C (zone USDA 7b)",
          floweringPeriod: 'Juin à Août',
          pruningPeriod: 'Mars à Avril',
        ),
      ),
      PlantDataNormalizer.normalize(
        const Plant(
          name: 'Hosta',
          exposure: 'Ombre',
          persistence: 'Caduc',
          hardiness: "Jusqu'à -20°C (zone USDA 6b)",
          floweringPeriod: 'Janvier à Février',
          pruningPeriod: 'Juin à Juillet',
        ),
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(home: PlantListPage(plantList: plants, currentMonth: 6)),
    );

    final chipContext = tester.element(find.byType(FilterChip).first);
    final filterChip = tester.widget<FilterChip>(find.byType(FilterChip).first);
    expect(
      filterChip.backgroundColor,
      Theme.of(chipContext).colorScheme.surfaceContainerLowest,
    );
    expect(filterChip.showCheckmark, isFalse);
    expect(filterChip.shape, isNull);
    expect(filterChip.side, BorderSide.none);
    expect(_visiblePlantNames(tester), ['Hosta', 'Oleander', 'Rose']);

    await tester.tap(find.byKey(const ValueKey('quick-filter-tender')));
    await tester.pumpAndSettle();
    expect(_visiblePlantNames(tester), ['Oleander']);

    await tester.tap(find.text('Toutes'));
    await tester.pumpAndSettle();
    expect(_visiblePlantNames(tester), ['Hosta', 'Oleander', 'Rose']);

    await tester.tap(find.byKey(const ValueKey('quick-filter-flowering')));
    await tester.pumpAndSettle();
    expect(_visiblePlantNames(tester), ['Oleander', 'Rose']);

    await tester.tap(find.byKey(const ValueKey('quick-filter-pruning')));
    await tester.pumpAndSettle();
    expect(_visiblePlantNames(tester), isEmpty);
    expect(
      find.text('Aucune plante ne correspond aux filtres.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('quick-filter-pruning')));
    await tester.pumpAndSettle();
    expect(_visiblePlantNames(tester), ['Oleander', 'Rose']);
  });

  testWidgets('filters by exposure and foliage, then sorts by name', (
    tester,
  ) async {
    const plants = [
      Plant(
        name: 'Zinnia',
        exposure: 'Soleil, Mi-ombre',
        persistence: 'Persistant',
      ),
      Plant(name: 'Rose', exposure: 'Soleil', persistence: 'Persistant'),
      Plant(name: 'Hosta', exposure: 'Ombre', persistence: 'Caduc'),
      Plant(name: 'Anemone', exposure: 'Soleil', persistence: 'Caduc'),
    ];
    await tester.pumpWidget(
      const MaterialApp(home: PlantListPage(plantList: plants)),
    );

    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    await _expandSection(tester, 'Exposition');
    await tester.tap(find.byKey(const ValueKey('exposure-Soleil')));
    await _expandSection(tester, 'Feuillage');
    await tester.tap(find.byKey(const ValueKey('foliage-Persistant')));
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();
    await _selectSortOrder(tester, 'Nom Z–A');

    expect(find.text('Zinnia'), findsOneWidget);
    expect(find.text('Rose'), findsOneWidget);
    expect(find.text('Hosta'), findsNothing);
    expect(find.text('Anemone'), findsNothing);
    expect(
      tester.getCenter(find.text('Zinnia')).dy,
      lessThan(tester.getCenter(find.text('Rose')).dy),
    );

    await tester.tap(find.byTooltip('Inverser le sens du tri'));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('Rose')).dy,
      lessThan(tester.getCenter(find.text('Zinnia')).dy),
    );
  });

  testWidgets('opens common filters and keeps the month range collapsed', (
    tester,
  ) async {
    const plants = [
      Plant(
        name: 'Rose',
        exposure: 'Soleil',
        persistence: 'Persistant',
        floweringPeriod: 'Juin à Août',
      ),
    ];
    await tester.pumpWidget(
      const MaterialApp(home: PlantListPage(plantList: plants)),
    );

    await _openFilters(tester);

    expect(find.byKey(const ValueKey('exposure-Soleil')), findsNothing);
    expect(find.byKey(const ValueKey('foliage-Persistant')), findsNothing);
    expect(find.text('Été'), findsNothing);
    await _expandSection(tester, 'Exposition');
    expect(find.byKey(const ValueKey('exposure-Soleil')), findsOneWidget);
    await _expandSection(tester, 'Feuillage');
    expect(find.byKey(const ValueKey('foliage-Persistant')), findsOneWidget);
    expect(find.text('< 50 cm'), findsNothing);
    await _expandSection(tester, 'Floraison');
    final verticalScrollables = find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('Été'),
      300,
      scrollable: verticalScrollables.last,
    );
    await tester.pumpAndSettle();
    expect(find.text('Été'), findsOneWidget);
    expect(find.byType(RangeSlider), findsNothing);
    expect(find.byType(Divider), findsWidgets);
    for (final tile in tester.widgetList<ExpansionTile>(
      find.byType(ExpansionTile),
    )) {
      expect(tile.shape, const Border());
      expect(tile.collapsedShape, const Border());
    }

    await _expandSection(tester, 'Hauteur');
    expect(find.text('< 50 cm'), findsOneWidget);

    await _expandSection(tester, 'Filtrer par mois');
    expect(find.byType(RangeSlider), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byKey(const ValueKey('flowering-month-section')),
        matching: find.byKey(const ValueKey('flowering-section')),
      ),
      findsNothing,
    );
  });

  testWidgets('filters height in meters and sorts heights in both directions', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    final plants = [
      Plant(name: 'Tiny', heightDescription: '40 cm'),
      Plant(name: 'Small', heightDescription: '90 cm'),
      Plant(name: 'Medium', heightDescription: '1.20 m'),
      Plant(name: 'Tall', heightDescription: '4 m'),
      Plant(name: 'Unknown'),
    ].map(PlantDataNormalizer.normalize).toList();
    await tester.pumpWidget(
      MaterialApp(home: PlantListPage(plantList: plants)),
    );

    await _openFilters(tester);
    await _selectSegment(tester, '50 cm à 1 m');
    await _applyFilters(tester);
    expect(_visiblePlantNames(tester), ['Small']);

    const expectedPlantsByHeightBand = {
      '< 50 cm': ['Tiny'],
      '1 à 3 m': ['Medium'],
      '> 3 m': ['Tall'],
    };
    for (final entry in expectedPlantsByHeightBand.entries) {
      await _openFilters(tester);
      await tester.tap(find.text('Réinitialiser'));
      await _selectSegment(tester, entry.key);
      await _applyFilters(tester);
      expect(_visiblePlantNames(tester), entry.value);
    }

    await _openFilters(tester);
    await tester.tap(find.text('Réinitialiser'));
    await _applyFilters(tester);
    await _selectSortOrder(tester, 'Hauteur croissante');
    expect(_visiblePlantNames(tester), [
      'Tiny',
      'Small',
      'Medium',
      'Tall',
      'Unknown',
    ]);

    await _selectSortOrder(tester, 'Hauteur décroissante');
    expect(_visiblePlantNames(tester), [
      'Tall',
      'Medium',
      'Small',
      'Tiny',
      'Unknown',
    ]);
  });

  testWidgets(
    'filters flowering by month or season and sorts flowering periods',
    (tester) async {
      const plants = [
        Plant(name: 'January', floweringPeriod: 'Janvier à Mars, Décembre'),
        Plant(name: 'February', floweringPeriod: 'Février à Avril'),
        Plant(name: 'March', floweringPeriod: 'Mars à Avril, Juin à Juillet'),
        Plant(name: 'Autumn', floweringPeriod: 'Septembre à Novembre'),
      ];
      await tester.pumpWidget(
        const MaterialApp(home: PlantListPage(plantList: plants)),
      );

      await _openFilters(tester);
      await _selectSegment(tester, 'Printemps');
      await _applyFilters(tester);
      await _selectSortOrder(tester, 'Floraison la plus précoce');
      expect(_visiblePlantNames(tester), ['January', 'February', 'March']);

      await _selectSortOrder(tester, 'Floraison la plus tardive');
      expect(_visiblePlantNames(tester), ['January', 'March', 'February']);

      await _openFilters(tester);
      await tester.tap(find.text('Réinitialiser'));
      await _selectMonthRange(tester, startMonth: 6, endMonth: 7);
      await _applyFilters(tester);
      expect(_visiblePlantNames(tester), ['March']);

      await _openFilters(tester);
      await _selectSegment(tester, 'Hiver');
      await _applyFilters(tester);
      expect(_visiblePlantNames(tester), ['January', 'March', 'February']);
    },
  );

  testWidgets('filters hardiness with cumulative bands', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    final plants = [
      Plant(name: 'Warm', hardiness: "Jusqu'à -12°C (zone USDA 8a)"),
      Plant(name: 'Boundary', hardiness: "Jusqu'à -18°C (zone USDA 7a)"),
      Plant(name: 'Colder', hardiness: "Jusqu'à -20.5°C (zone USDA 6b)"),
      Plant(name: 'Hardy', hardiness: "Jusqu'à -29°C (zone USDA 5)"),
      Plant(name: 'Unknown'),
    ].map(PlantDataNormalizer.normalize).toList();
    await tester.pumpWidget(
      MaterialApp(home: PlantListPage(plantList: plants)),
    );

    await _openFilters(tester);
    await _selectHardinessChip(tester, '> -15 à ≤ -10 °C');
    await _applyFilters(tester);
    expect(_visiblePlantNames(tester), ['Warm']);

    await _openFilters(tester);
    await _selectHardinessChip(tester, '≤ -15 °C');
    await _applyFilters(tester);
    expect(_visiblePlantNames(tester), ['Boundary', 'Colder', 'Hardy', 'Warm']);

    await _openFilters(tester);
    await _selectHardinessChip(tester, 'Non précisé');
    await _applyFilters(tester);
    expect(_visiblePlantNames(tester), [
      'Boundary',
      'Colder',
      'Hardy',
      'Unknown',
      'Warm',
    ]);

    await _openFilters(tester);
    await tester.tap(find.text('Réinitialiser'));
    await _applyFilters(tester);
    expect(_visiblePlantNames(tester), [
      'Boundary',
      'Colder',
      'Hardy',
      'Unknown',
      'Warm',
    ]);
  });
}

Future<void> _openFilters(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Filtres'));
  await tester.pumpAndSettle();
}

Future<void> _selectSegment(WidgetTester tester, String label) async {
  final option = find.text(label);
  if (option.evaluate().isEmpty) {
    final sectionTitle =
        ['< 50 cm', '50 cm à 1 m', '1 à 3 m', '> 3 m'].contains(label)
        ? 'Hauteur'
        : 'Floraison';
    await _expandSection(tester, sectionTitle);
  }
  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
  await tester.tap(option);
}

Future<void> _selectMonthRange(
  WidgetTester tester, {
  required int startMonth,
  required int endMonth,
}) async {
  await _expandSection(tester, 'Filtrer par mois');
  final slider = find.byKey(const ValueKey('flowering-month-range'));
  await tester.ensureVisible(slider);
  await tester.pumpAndSettle();
  var rect = tester.getRect(slider);
  final trackWidth = rect.width - 24;
  final centerY = rect.center.dy;
  await tester.dragFrom(
    Offset(rect.left + 12, centerY),
    Offset(trackWidth * (startMonth - 1) / 11, 0),
  );
  await tester.pumpAndSettle();

  rect = tester.getRect(slider);
  await tester.dragFrom(
    Offset(rect.right - 12, rect.center.dy),
    Offset(-trackWidth * (12 - endMonth) / 11, 0),
  );
  await tester.pumpAndSettle();
}

Future<void> _expandSection(WidgetTester tester, String title) async {
  final sectionTitle = find.text(title);
  final verticalScrollables = find.byWidgetPredicate(
    (widget) =>
        widget is Scrollable && widget.axisDirection == AxisDirection.down,
  );
  await tester.scrollUntilVisible(
    sectionTitle,
    300,
    scrollable: verticalScrollables.last,
  );
  await tester.ensureVisible(sectionTitle);
  await tester.pumpAndSettle();
  await tester.tap(sectionTitle);
  await tester.pumpAndSettle();
}

Future<void> _selectHardinessChip(WidgetTester tester, String label) async {
  await _expandSection(tester, 'Rusticité');
  final chip = find.widgetWithText(AppFilterChip, label);
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

Future<void> _selectSortOrder(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Trier les plantes'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _applyFilters(WidgetTester tester) async {
  await tester.tap(find.text('Appliquer'));
  await tester.pumpAndSettle();
}

List<String> _visiblePlantNames(WidgetTester tester) {
  const titleKeyPrefix = 'plant-list-title-';
  return tester
      .widgetList<Text>(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              widget.key is ValueKey<String> &&
              (widget.key! as ValueKey<String>).value.startsWith(
                titleKeyPrefix,
              ),
        ),
      )
      .map((text) => text.data!)
      .toList();
}
