import 'plant_variety.dart';

class PlantIndividual {
  const PlantIndividual({
    required this.id,
    required this.variety,
    this.area,
    this.wish,
  });

  factory PlantIndividual.fromMap(
    Map<String, dynamic> map,
    PlantVariety variety,
  ) {
    return PlantIndividual(
      id: (map['individual_id'] as num).toInt(),
      variety: variety,
      area: map['individual_area']?.toString(),
      wish: map['individual_wish']?.toString(),
    );
  }

  final int id;
  final PlantVariety variety;
  final String? area;
  final String? wish;
}
