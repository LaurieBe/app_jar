import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_event_page.dart';
import 'package:app_jar/plant_events.dart';
import 'package:app_jar/widgets/plant_row_thumbnail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('flowering page lists plants with name and area', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PlantEventPage(
          eventType: PlantEventType.flowering,
          plants: [
            Plant(
              name: 'Rosier',
              area: 'Massif sud',
              imageUrl: 'https://exemple.com/r.jpg',
              color: 'Rose',
              flowerEnd: 'Février',
            ),
          ],
        ),
      ),
    );
    expect(find.text('Rosier'), findsOneWidget);
    expect(tester.widget<Text>(find.text('Rosier')).maxLines, 2);
    expect(find.textContaining('Massif sud'), findsOneWidget);
    expect(find.textContaining('Rose · jusqu’à février'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(
      tester.getSize(find.byType(Image)).height,
      lessThan(150),
      reason: 'La vignette doit rester compacte dans une liste',
    );
  });

  testWidgets('flowering tile shows scent between colour and end of bloom', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PlantEventPage(
          eventType: PlantEventType.flowering,
          plants: [
            Plant(
              name: 'Sarcococca',
              color: 'blanc, crème',
              flowerScent: 'Parfumée, jasmin',
              flowerEnd: 'Mars',
            ),
          ],
        ),
      ),
    );
    expect(
      find.textContaining('blanc, crème · Parfumée, jasmin · jusqu’à mars'),
      findsOneWidget,
    );
  });

  testWidgets('flowering tile without scent omits it from details', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PlantEventPage(
          eventType: PlantEventType.flowering,
          plants: [Plant(name: 'Rosier', color: 'Rose')],
        ),
      ),
    );
    expect(find.textContaining('Rose ·'), findsNothing);
    expect(find.textContaining('Rose'), findsOneWidget);
  });

  testWidgets('flowering tiles have uniform height', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PlantEventPage(
          eventType: PlantEventType.flowering,
          plants: [
            Plant(
              name: 'Sarcococca',
              area: 'Massif nord',
              color: 'blanc, crème',
              flowerScent: 'Parfumée, jasmin',
              flowerEnd: 'Mars',
            ),
            Plant(name: 'Rosier'),
          ],
        ),
      ),
    );
    final thumbnails = find.byType(PlantRowThumbnail);
    expect(tester.getSize(thumbnails.first).height, greaterThan(0));
    expect(
      tester.getSize(thumbnails.first).height,
      tester.getSize(thumbnails.at(1)).height,
      reason: 'Toutes les tuiles doivent avoir la même hauteur',
    );
  });

  testWidgets('flowering details wrap on two lines', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PlantEventPage(
          eventType: PlantEventType.flowering,
          plants: [
            Plant(
              name: 'Sarcococca',
              color: 'blanc, crème',
              flowerScent: 'Parfumée, jasmin',
              flowerEnd: 'Mars',
            ),
          ],
        ),
      ),
    );
    final detailsText = tester.widget<Text>(
      find.textContaining('blanc, crème'),
    );
    expect(detailsText.maxLines, 2);
  });

  testWidgets('flowering tile opens the plant page on tap', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PlantEventPage(
          eventType: PlantEventType.flowering,
          plants: [Plant(name: 'Rosier', color: 'Rose')],
        ),
      ),
    );
    await tester.tap(find.text('Rosier'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('plant-title-header')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pruning page shows pruning advice and month in title', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PlantEventPage(
          eventType: PlantEventType.pruning,
          plants: [
            Plant(
              name: 'Hortensia',
              pruningDescription: 'Raccourcir les tiges.',
            ),
          ],
        ),
      ),
    );
    expect(find.text('Raccourcir les tiges.'), findsOneWidget);
    expect(find.textContaining('Tailles de'), findsOneWidget);
  });

  testWidgets('pruning tile shows thumbnail beside title and advice below', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PlantEventPage(
          eventType: PlantEventType.pruning,
          plants: [
            Plant(
              name: 'Hortensia',
              area: 'Massif nord',
              pruning: 'Taille 1 fois par an',
              imageUrl: 'https://exemple.com/h.jpg',
              pruningDescription: 'Raccourcir les tiges.',
            ),
          ],
        ),
      ),
    );
    final image = find.byType(Image);
    expect(tester.getSize(image).width, 56);
    expect(tester.getSize(image).height, 56);
    expect(find.textContaining('1 fois par an'), findsOneWidget);
    expect(tester.widget<Text>(find.text('Hortensia')).maxLines, 2);
    expect(
      tester.getTopLeft(find.text('Raccourcir les tiges.')).dy,
      greaterThan(tester.getBottomRight(find.text('Hortensia')).dy),
      reason: 'Le descriptif doit passer sous la ligne vignette + titre',
    );
    expect(
      tester.widget<Text>(find.text('Raccourcir les tiges.')).maxLines,
      isNull,
      reason: 'Le descriptif ne doit pas être tronqué',
    );
  });

  testWidgets('plant without image and advice renders without crash', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PlantEventPage(
          eventType: PlantEventType.pruning,
          plants: [Plant(name: 'Lavande')],
        ),
      ),
    );
    expect(find.text('Lavande'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
