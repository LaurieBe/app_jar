import 'package:app_jar/plant_events.dart';
import 'package:app_jar/widgets/home_event_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpCard(WidgetTester tester, HomeEventCard card) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: card)));
  }

  testWidgets('flowering card shows title, count and opens on tap', (
    tester,
  ) async {
    var tapped = false;
    await pumpCard(
      tester,
      HomeEventCard(
        key: const ValueKey('card'),
        type: PlantEventType.flowering,
        plantCount: 3,
        onTap: () => tapped = true,
      ),
    );
    expect(find.text('Floraisons du moment'), findsOneWidget);
    expect(find.text('3 plante(s) en fleurs'), findsOneWidget);
    expect(find.text('Voir la liste'), findsOneWidget);
    expect(find.byIcon(Icons.local_florist), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('card')));
    expect(tapped, isTrue);
  });

  testWidgets('pruning card shows title, count and scissors icon', (
    tester,
  ) async {
    await pumpCard(
      tester,
      HomeEventCard(
        key: const ValueKey('card'),
        type: PlantEventType.pruning,
        plantCount: 1,
        onTap: () {},
      ),
    );
    expect(find.text('Tailles à faire'), findsOneWidget);
    expect(find.text('1 plante(s) à tailler'), findsOneWidget);
    expect(find.byIcon(Icons.content_cut), findsOneWidget);
  });
}
