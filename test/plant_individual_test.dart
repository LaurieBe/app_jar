import 'package:app_jar/plant_individual.dart';
import 'package:app_jar/plant_variety.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fromMap keeps the variety identity and personal fields', () {
    const variety = PlantVariety(id: 7, name: 'Rosier');
    final individual = PlantIndividual.fromMap({
      'individual_id': 4,
      'individual_area': 'Salon',
      'individual_wish': 'À conserver',
    }, variety);

    expect(individual.id, 4);
    expect(individual.variety, same(variety));
    expect(individual.area, 'Salon');
    expect(individual.wish, 'À conserver');
  });
}
