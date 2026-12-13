import 'package:app_jar/homepage.dart';
import 'package:app_jar/model.dart';
import 'package:app_jar/plant.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows app version and build number on the home page', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    PackageInfo.setMockInitialValues(
      appName: "Lil'garden",
      packageName: 'app_jar',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppModel(),
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Plantes'), findsNWidgets(2));
    expect(find.text('Zones'), findsNWidgets(2));
    expect(find.text('Alerte météo'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(
      (tester.widget<GridView>(find.byType(GridView)).gridDelegate
              as SliverGridDelegateWithFixedCrossAxisCount)
          .crossAxisCount,
      2,
    );

    final plantCard = find
        .ancestor(of: find.text('Plantes'), matching: find.byType(Card))
        .first;
    expect(
      find.descendant(of: plantCard, matching: find.byType(Column)),
      findsOneWidget,
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(find.text('v1.0.0+1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bottom navigation switches between the three main pages', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppModel(),
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    final navigationBar = find.byType(NavigationBar);
    final navigationBarContext = tester.element(navigationBar);
    final navigationBarTheme = NavigationBarTheme.of(navigationBarContext);
    final colors = Theme.of(navigationBarContext).colorScheme;
    const selectedState = {WidgetState.selected};
    const unselectedState = <WidgetState>{};
    expect(
      navigationBarTheme.iconTheme!.resolve(selectedState)!.color,
      colors.onPrimaryContainer,
    );
    expect(
      navigationBarTheme.iconTheme!.resolve(unselectedState)!.color,
      colors.onSecondaryContainer,
    );
    expect(
      navigationBarTheme.labelTextStyle!.resolve(selectedState)!.color,
      colors.onPrimaryContainer,
    );
    expect(
      navigationBarTheme.labelTextStyle!.resolve(unselectedState)!.color,
      colors.onSecondaryContainer,
    );
    expect(tester.getSize(find.byType(IndexedStack)).height, greaterThan(500));
    expect(
      find.ancestor(of: navigationBar, matching: find.byType(SafeArea)),
      findsWidgets,
    );

    final plantsDestination = find.descendant(
      of: navigationBar,
      matching: find.text('Plantes'),
    );
    await tester.tap(plantsDestination);
    await tester.pumpAndSettle();

    expect(tester.widget<NavigationBar>(navigationBar).selectedIndex, 1);
    expect(find.byType(SearchBar), findsOneWidget);
    expect(find.byTooltip('Filtres'), findsOneWidget);
    final plantPageScaffold = find
        .ancestor(
          of: find.byTooltip('Filtres'),
          matching: find.byType(Scaffold),
        )
        .first;
    expect(tester.getSize(plantPageScaffold).height, greaterThan(500));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.widget<NavigationBar>(navigationBar).selectedIndex, 0);

    final zonesDestination = find.descendant(
      of: navigationBar,
      matching: find.text('Zones'),
    );
    await tester.tap(zonesDestination);
    await tester.pumpAndSettle();

    expect(tester.widget<NavigationBar>(navigationBar).selectedIndex, 2);
    expect(
      find.text('Aucune zone renseignée pour vos plantes.'),
      findsOneWidget,
    );

    final homeDestination = find.descendant(
      of: navigationBar,
      matching: find.text('Accueil'),
    );
    await tester.tap(homeDestination);
    await tester.pumpAndSettle();

    expect(tester.widget<NavigationBar>(navigationBar).selectedIndex, 0);
    await tester.drag(find.byType(ListView).first, const Offset(0, -800));
    await tester.pumpAndSettle();
    expect(find.text('Explorer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows event cards for plants active this month', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    PackageInfo.setMockInitialValues(
      appName: "Lil'garden",
      packageName: 'app_jar',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );

    final model = AppModel()
      ..addPlant(
        const Plant(
          name: 'Test A',
          sourceUrl: 'https://plantes.test/a',
          floweringPeriod: 'Toute l’année',
          pruningPeriod: 'Toute l’année',
        ),
      )
      ..addPlant(
        const Plant(
          name: 'Test B',
          sourceUrl: 'https://plantes.test/b',
          floweringPeriod: 'Toute l’année',
          pruningPeriod: 'Toute l’année',
        ),
      );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: model,
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('home-flowering-card')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-pruning-card')), findsOneWidget);
    expect(find.text('2 plante(s) en fleurs'), findsOneWidget);
    expect(find.text('2 plante(s) à tailler'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home-flowering-card')));
    await tester.pumpAndSettle();
    expect(find.text('Test A'), findsOneWidget);
    expect(find.text('Test B'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hides event cards when collection is empty', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    PackageInfo.setMockInitialValues(
      appName: "Lil'garden",
      packageName: 'app_jar',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppModel(),
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('home-flowering-card')), findsNothing);
    expect(find.byKey(const ValueKey('home-pruning-card')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admin page saves the scraper API base URL', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppModel(),
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Recharger'), findsNothing);
    expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
    await tester.tap(find.byTooltip('Administration'));
    await tester.pumpAndSettle();

    expect(find.text('Administration'), findsOneWidget);
    expect(find.text('PLANT_SCRAPER_BASE_URL'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField).at(0),
      'http://10.0.2.2:8765',
    );
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));

    await tester.ensureVisible(find.byType(TextField).at(1));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), '75001');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Enregistrer le code postal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer le code postal'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getString('plant_scraper_base_url'),
      'http://10.0.2.2:8765',
    );
    expect(preferences.getString('weather_postal_code'), '75001');
    expect(tester.takeException(), isNull);
  });
}
