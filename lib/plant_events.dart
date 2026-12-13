import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_data.dart';

enum PlantEventType { flowering, pruning }

Set<int> floweringMonthsForPlant(Plant plant) {
  final months = floweringMonthsForPeriod(plant.floweringPeriod);
  if (months.isNotEmpty) return months;

  final dates = [
    plant.flowerBegin?.trim(),
    plant.flowerEnd?.trim(),
  ].whereType<String>().where((date) => date.isNotEmpty).join(' à ');
  return floweringMonthsForPeriod(dates);
}

List<Plant> plantsFloweringInMonth(List<Plant> plants, int month) {
  return plants
      .where((plant) => floweringMonthsForPlant(plant).contains(month))
      .toList();
}

List<Plant> plantsToPruneInMonth(List<Plant> plants, int month) {
  return plants
      .where(
        (plant) =>
            floweringMonthsForPeriod(plant.pruningPeriod).contains(month),
      )
      .toList();
}
