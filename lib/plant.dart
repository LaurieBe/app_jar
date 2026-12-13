class Plant {
  const Plant({
    required this.name,
    this.scientificName,
    this.sourceUrl,
    this.imageUrl,
    this.type,
    this.heightDescription,
    this.heightMinimumMeters,
    this.heightMaximumMeters,
    this.width,
    this.growth,
    this.exposure,
    this.hardiness,
    this.hardinessLabel,
    this.hardinessTemperatureCelsius,
    this.ph,
    this.soil,
    this.watering,
    this.floweringPeriod,
    this.inflorescenceType,
    this.plantingPeriod,
    this.pruning,
    this.pruningDescription,
    this.pruningPeriod,
    this.flowerScent,
    this.area,
    this.color,
    this.flowerBegin,
    this.flowerEnd,
    this.fruitEnd,
    this.fruitBegin,
    this.leavesEnd,
    this.leavesBegin,
    this.wish,
    this.comment,
    this.persistence,
    this.foliageColor,
    this.leavesDescription,
  });
  final String name;
  final String? scientificName;
  final String? sourceUrl;
  final String? imageUrl;
  final String? type;
  final String? heightDescription;
  final double? heightMinimumMeters;
  final double? heightMaximumMeters;

  double? get heightRepresentativeMeters {
    final minimum = heightMinimumMeters;
    final maximum = heightMaximumMeters;
    if (minimum == null || maximum == null) return null;
    return (minimum + maximum) / 2;
  }

  final String? width;
  final String? growth;
  final String? exposure;
  final String? soil;
  final String? ph;
  final String? watering;
  final String? hardinessLabel;
  final double? hardinessTemperatureCelsius;
  final String? floweringPeriod;
  final String? inflorescenceType;
  final String? plantingPeriod;
  final String? pruning;
  final String? pruningDescription;
  final String? pruningPeriod;
  final String? flowerScent;
  final String? hardiness;
  final String? area;
  final String? color;
  final String? flowerBegin;
  final String? flowerEnd;
  final String? fruitEnd;
  final String? fruitBegin;
  final String? leavesEnd;
  final String? leavesBegin;
  final String? wish;
  final String? comment;
  final String? persistence;
  final String? foliageColor;
  final String? leavesDescription;
}
