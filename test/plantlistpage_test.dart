import 'package:app_jar/plant.dart';
import 'package:app_jar/plantlistpage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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

    expect(find.text('Filtres'), findsOneWidget);
  });
}
