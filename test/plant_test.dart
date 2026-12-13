import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps the flower scent during normalization', () {
    final plant = PlantDataNormalizer.normalize(
      const Plant(name: 'Magnolia', flowerScent: 'Parfumé'),
    );

    expect(plant.flowerScent, 'Parfumé');
  });

  test('normalizes dimensions and stores meter ranges for filtering', () {
    final plant = PlantDataNormalizer.normalize(
      const Plant(
        name: 'Magnolia',
        heightDescription: '1.20 m à 3,0 m',
        width: '0,75 m',
      ),
    );

    expect(plant.heightDescription, '1,20 m à 3 m');
    expect(plant.heightMinimumMeters, 1.2);
    expect(plant.heightMaximumMeters, 3);
    expect(plant.heightRepresentativeMeters, 2.1);
    expect(plant.width, '75 cm');
  });

  test('normalizes scalar heights and hardiness data', () {
    final plant = PlantDataNormalizer.normalize(
      const Plant(
        name: 'Rose',
        heightDescription: '0.9 m',
        hardiness: "Jusqu'à -18,5°C (zone USDA 7a)",
      ),
    );

    expect(plant.heightDescription, '0,9 m');
    expect(plant.heightMinimumMeters, 0.9);
    expect(plant.heightMaximumMeters, 0.9);
    expect(plant.hardiness, "Jusqu'à -18,5°C (zone USDA 7a)");
    expect(plant.hardinessLabel, '-18,5°C');
    expect(plant.hardinessTemperatureCelsius, -18.5);
  });

  test('removes duplicate pruning instructions during normalization', () {
    final plant = PlantDataNormalizer.normalize(
      const Plant(
        name: 'Albizia',
        pruning: ' Tailler après la floraison. ',
        pruningDescription: 'Tailler  après la floraison.',
      ),
    );

    expect(plant.pruning, isNull);
    expect(plant.pruningDescription, 'Tailler  après la floraison.');
  });
}
