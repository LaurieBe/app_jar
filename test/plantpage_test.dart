import 'package:app_jar/plant.dart';
import 'package:app_jar/plantpage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('plant details show grouped information above the system inset', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final plant = Plant(
      name: 'Rosier',
      scientificName: 'Rosa',
      size: 1.2,
      width: '1 m',
      growth: 'Modérée',
      area: 'Terrasse',
      type: 'Arbuste',
      comment: 'Une plante adaptée au jardin.',
      exposure: 'Soleil',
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

    expect(find.text('Mes plantes'), findsOneWidget);
    expect(find.text('Rosier'), findsOneWidget);
    expect(find.text('Rosa'), findsOneWidget);
    expect(find.text('Terrasse'), findsOneWidget);
    expect(find.text('Hauteur'), findsOneWidget);
    expect(find.text('Largeur'), findsOneWidget);
    expect(find.text('Croissance'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final viewport = tester.getRect(find.byType(CustomScrollView));
    expect(viewport.bottom, 776);
  });
}
