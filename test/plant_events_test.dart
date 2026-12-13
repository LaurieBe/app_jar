import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_events.dart';
import 'package:flutter_test/flutter_test.dart';

Plant plant({String? flowering, String? begin, String? end, String? pruning}) {
  return Plant(
    name: 'Test',
    floweringPeriod: flowering,
    flowerBegin: begin,
    flowerEnd: end,
    pruningPeriod: pruning,
  );
}

void main() {
  test('floweringMonthsForPlant uses floweringPeriod when present', () {
    expect(floweringMonthsForPlant(plant(flowering: 'Juin à Août')), {6, 7, 8});
  });

  test('floweringMonthsForPlant falls back to flowerBegin and flowerEnd', () {
    expect(floweringMonthsForPlant(plant(begin: 'Avril', end: 'Mai')), {4, 5});
  });

  test('plantsFloweringInMonth keeps plants flowering in the given month', () {
    final plants = [
      plant(flowering: 'Juin à Août'),
      plant(flowering: 'Toute l’année'),
      plant(pruning: 'Mars'),
    ];
    expect(plantsFloweringInMonth(plants, 7).length, 2);
    expect(
      plantsFloweringInMonth(plants, 7)[1].floweringPeriod,
      'Toute l’année',
    );
  });

  test('plantsToPruneInMonth keeps plants pruned in the given month', () {
    final plants = [plant(pruning: 'Février à Mars'), plant(flowering: 'Mars')];
    expect(plantsToPruneInMonth(plants, 2).length, 1);
    expect(plantsToPruneInMonth(plants, 8), isEmpty);
  });
}
