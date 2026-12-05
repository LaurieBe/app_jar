import 'package:app_jar/area.dart';
import 'package:app_jar/plant.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('groups plants by their actual area', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MyAreaPage(
          plantList: [
            Plant(name: 'Rose', area: 'Terrasse'),
            Plant(name: 'Menthe', area: 'terrasse'),
            Plant(name: 'Hosta', area: 'Ombre'),
            Plant(name: 'Sans zone'),
          ],
        ),
      ),
    );

    expect(find.text('Terrasse'), findsOneWidget);
    expect(find.text('2 plante(s) : Rose, Menthe'), findsOneWidget);
    expect(find.text('Ombre'), findsOneWidget);
    expect(find.text('Sans zone'), findsNothing);
  });

  testWidgets('shows an honest empty state when no plant has an area',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MyAreaPage(
          plantList: [Plant(name: 'Rose')],
        ),
      ),
    );

    expect(
      find.text('Aucune zone renseignée pour vos plantes.'),
      findsOneWidget,
    );
  });
}
