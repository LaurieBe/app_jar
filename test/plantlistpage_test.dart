import 'package:app_jar/plant.dart';
import 'package:app_jar/plantlistpage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('plant list app bar floats and stays pinned while scrolling',
      (tester) async {
    final plants = List.generate(
      30,
      (index) => Plant(name: 'Plant $index'),
    );
    await tester.pumpWidget(
      MaterialApp(home: PlantListPage(plantList: plants)),
    );

    final appBar = tester.widget<SliverAppBar>(find.byType(SliverAppBar));
    expect(appBar.pinned, isTrue);
    expect(appBar.floating, isTrue);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();

    expect(find.text('Plantes'), findsOneWidget);
  });

  testWidgets('search opens full-screen and filter opens bottom sheet',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PlantListPage(
          plantList: [Plant(name: 'Rose', scientificName: 'Rosa')],
        ),
      ),
    );

    expect(find.text('Plantes'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    await tester.tap(find.byTooltip('Rechercher'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Rose'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'orchid');
    await tester.pumpAndSettle();
    expect(
      find.text('Aucune plante correspondante dans la liste enregistrée.'),
      findsOneWidget,
    );
    expect(find.text('Lancer une recherche en ligne'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();

    expect(find.text('Filtres et tri'), findsOneWidget);
  });

  testWidgets('filters by exposure and foliage, then sorts by name',
      (tester) async {
    const plants = [
      Plant(
        name: 'Zinnia',
        exposure: 'Soleil, Mi-ombre',
        persistence: 'Persistant',
      ),
      Plant(
        name: 'Rose',
        exposure: 'Soleil',
        persistence: 'Persistant',
      ),
      Plant(
        name: 'Hosta',
        exposure: 'Ombre',
        persistence: 'Caduc',
      ),
      Plant(
        name: 'Anemone',
        exposure: 'Soleil',
        persistence: 'Caduc',
      ),
    ];
    await tester.pumpWidget(
      const MaterialApp(home: PlantListPage(plantList: plants)),
    );

    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Soleil'));
    await tester.tap(find.text('Persistant'));
    await _selectDropdownItem(tester, 'plant-sort-order', 'Nom Z–A');
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();

    expect(find.text('Zinnia'), findsOneWidget);
    expect(find.text('Rose'), findsOneWidget);
    expect(find.text('Hosta'), findsNothing);
    expect(find.text('Anemone'), findsNothing);
    expect(
      tester.getCenter(find.text('Zinnia')).dy,
      lessThan(tester.getCenter(find.text('Rose')).dy),
    );
  });

  testWidgets('opens common filters and keeps the month range collapsed',
      (tester) async {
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

    expect(find.text('Soleil'), findsOneWidget);
    expect(find.text('Persistant'), findsOneWidget);
    expect(find.text('Moins de 50 cm'), findsNothing);
    expect(find.text('Été'), findsOneWidget);
    expect(find.byType(RangeSlider), findsNothing);

    await _expandSection(tester, 'Hauteur');
    expect(find.text('Moins de 50 cm'), findsOneWidget);

    await _expandSection(tester, 'Filtrer par mois');
    expect(find.byType(RangeSlider), findsOneWidget);
  });

  testWidgets('filters height in meters and sorts heights in both directions',
      (tester) async {
    const plants = [
      Plant(name: 'Tiny', size: 40, heightDescription: '40 cm'),
      Plant(name: 'Small', size: 90, heightDescription: '90 cm'),
      Plant(name: 'Medium', size: 1.2, heightDescription: '1.20 m'),
      Plant(name: 'Tall', size: 4, heightDescription: '4 m'),
      Plant(name: 'Unknown'),
    ];
    await tester.pumpWidget(
      const MaterialApp(home: PlantListPage(plantList: plants)),
    );

    await _openFilters(tester);
    await _selectSegment(tester, '50 cm à moins de 1 m');
    await _applyFilters(tester);
    expect(_visiblePlantNames(tester), ['Small']);

    const expectedPlantsByHeightBand = {
      'Moins de 50 cm': ['Tiny'],
      '1 à 3 m': ['Medium'],
      'Plus de 3 m': ['Tall'],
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
    await _selectDropdownItem(
      tester,
      'plant-sort-order',
      'Hauteur croissante',
    );
    await _applyFilters(tester);
    expect(_visiblePlantNames(tester),
        ['Tiny', 'Small', 'Medium', 'Tall', 'Unknown']);

    await _openFilters(tester);
    await _selectDropdownItem(
      tester,
      'plant-sort-order',
      'Hauteur décroissante',
    );
    await _applyFilters(tester);
    expect(_visiblePlantNames(tester),
        ['Tall', 'Medium', 'Small', 'Tiny', 'Unknown']);
  });

  testWidgets(
      'filters flowering by month or season and sorts by earliest month',
      (tester) async {
    const plants = [
      Plant(
        name: 'January',
        floweringPeriod: 'Janvier à Mars, Décembre',
      ),
      Plant(name: 'February', floweringPeriod: 'Février à Avril'),
      Plant(
        name: 'March',
        floweringPeriod: 'Mars à Avril, Juin à Juillet',
      ),
      Plant(name: 'Autumn', floweringPeriod: 'Septembre à Novembre'),
    ];
    await tester.pumpWidget(
      const MaterialApp(home: PlantListPage(plantList: plants)),
    );

    await _openFilters(tester);
    await _selectSegment(tester, 'Printemps');
    await _selectDropdownItem(
      tester,
      'plant-sort-order',
      'Floraison la plus précoce',
    );
    await _applyFilters(tester);
    expect(_visiblePlantNames(tester), ['January', 'February', 'March']);

    await _openFilters(tester);
    await tester.tap(find.text('Réinitialiser'));
    await _selectMonthRange(tester, startMonth: 6, endMonth: 7);
    await _applyFilters(tester);
    expect(_visiblePlantNames(tester), ['March']);

    await _openFilters(tester);
    await _selectSegment(tester, 'Hiver');
    await _applyFilters(tester);
    expect(_visiblePlantNames(tester), ['February', 'January', 'March']);
  });

  testWidgets('filters hardiness by the selected minimum temperature',
      (tester) async {
    const plants = [
      Plant(name: 'Warm', hardiness: "Jusqu'à -12°C (zone USDA 8a)"),
      Plant(name: 'Boundary', hardiness: "Jusqu'à -18°C (zone USDA 7a)"),
      Plant(name: 'Colder', hardiness: "Jusqu'à -20.5°C (zone USDA 6b)"),
      Plant(name: 'Hardy', hardiness: "Jusqu'à -29°C (zone USDA 5)"),
      Plant(name: 'Unknown'),
    ];
    await tester.pumpWidget(
      const MaterialApp(home: PlantListPage(plantList: plants)),
    );

    await _openFilters(tester);
    await _selectDropdownItem(
      tester,
      'hardiness-threshold',
      'Jusqu’à -18 °C ou plus froid',
    );
    await _applyFilters(tester);

    expect(_visiblePlantNames(tester), ['Boundary', 'Colder', 'Hardy']);
  });
}

Future<void> _openFilters(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Filtres'));
  await tester.pumpAndSettle();
}

Future<void> _selectSegment(WidgetTester tester, String label) async {
  final option = find.text(label);
  if (option.evaluate().isEmpty) {
    final sectionTitle = [
      'Moins de 50 cm',
      '50 cm à moins de 1 m',
      '1 à 3 m',
      'Plus de 3 m',
    ].contains(label)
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

Future<void> _selectDropdownItem(
  WidgetTester tester,
  String key,
  String label,
) async {
  await _expandSection(
    tester,
    key == 'hardiness-threshold' ? 'Rusticité' : 'Trier par',
  );
  final dropdown = find.byKey(ValueKey(key));
  final verticalScrollables = find.byWidgetPredicate(
    (widget) =>
        widget is Scrollable && widget.axisDirection == AxisDirection.down,
  );
  await tester.scrollUntilVisible(
    dropdown,
    300,
    scrollable: verticalScrollables.last,
  );
  await tester.pumpAndSettle();
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> _applyFilters(WidgetTester tester) async {
  await tester.tap(find.text('Appliquer'));
  await tester.pumpAndSettle();
}

List<String> _visiblePlantNames(WidgetTester tester) {
  return tester
      .widgetList<ListTile>(find.byType(ListTile))
      .map((tile) => (tile.title! as Text).data!)
      .toList();
}
