class Plant {
  const Plant({
    required this.name,
    this.scientificName,
    this.sourceUrl,
    this.imageUrl,
    this.type,
    this.size,
    this.heightDescription,
    this.width,
    this.growth,
    this.exposure,
    this.hardiness,
    this.ph,
    this.soil,
    this.watering,
    this.floweringPeriod,
    this.inflorescenceType,
    this.plantingPeriod,
    this.pruning,
    this.pruningDescription,
    this.pruningPeriod,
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
  final double? size;
  final String? heightDescription;

  String? get sizeLabel {
    final description = heightDescription?.trim();
    if (description != null && description.isNotEmpty) {
      final withoutZeroDecimals = description.replaceAllMapped(
        RegExp(r'(\d)[,.]0+(?=\D|$)'),
        (match) => match.group(1)!,
      );
      return withoutZeroDecimals.replaceAllMapped(
        RegExp(r'(\d)\.(\d)'),
        (match) => '${match.group(1)},${match.group(2)}',
      );
    }

    final height = size;
    if (height == null) return null;

    final isCentimeters = height < 1;
    final displayedHeight = isCentimeters ? height * 100 : height;
    final formattedHeight = displayedHeight
        .toStringAsFixed(2)
        .replaceAllMapped(
          RegExp(r'(\d)[,.]0+(?=\D|$)'),
          (match) => match.group(1)!,
        )
        .replaceAll('.', ',');
    return '$formattedHeight ${isCentimeters ? 'cm' : 'm'}';
  }

  final String? width;
  final String? growth;
  final String? exposure;
  final String? soil;
  final String? ph;
  final String? watering;
  final String? floweringPeriod;
  final String? inflorescenceType;
  final String? plantingPeriod;
  final String? pruning;
  final String? pruningDescription;
  final String? pruningPeriod;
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
