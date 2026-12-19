class PlantVariety {
  const PlantVariety({
    required this.id,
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
    this.color,
    this.flowerBegin,
    this.flowerEnd,
    this.fruitEnd,
    this.fruitBegin,
    this.leavesEnd,
    this.leavesBegin,
    this.comment,
    this.persistence,
    this.foliageColor,
    this.leavesDescription,
  });

  factory PlantVariety.fromMap(Map<String, dynamic> map) {
    return PlantVariety(
      id: (map['id'] as num).toInt(),
      name: map['nom_complet']?.toString() ?? '',
      scientificName: map['nom_latin']?.toString(),
      sourceUrl: map['url']?.toString(),
      imageUrl: map['image_url']?.toString(),
      type: map['type']?.toString(),
      heightDescription: map['hauteur']?.toString(),
      heightMinimumMeters: _parseDouble(map['hauteur_min_m']),
      heightMaximumMeters: _parseDouble(map['hauteur_max_m']),
      width: map['largeur']?.toString(),
      growth: map['croissance']?.toString(),
      exposure: map['exposition']?.toString(),
      hardiness: map['rusticite']?.toString(),
      hardinessLabel: map['rusticite_label']?.toString(),
      hardinessTemperatureCelsius: _parseDouble(map['rusticite_celsius']),
      ph: map['ph_sol']?.toString(),
      soil: map['type_sol']?.toString(),
      watering: map['humidite_sol']?.toString(),
      floweringPeriod: map['periode_floraison']?.toString(),
      inflorescenceType: map['type_inflorescence']?.toString(),
      plantingPeriod: map['periode_plantation']?.toString(),
      pruning: map['taille']?.toString(),
      pruningDescription: map['desc_taille']?.toString(),
      pruningPeriod: map['periode_taille']?.toString(),
      flowerScent: map['parfum']?.toString(),
      color: map['couleur_fleur']?.toString(),
      comment: map['description']?.toString(),
      persistence: map['persistance_feuillage']?.toString(),
      foliageColor: map['couleur_feuillage']?.toString(),
      leavesDescription: map['feuillage']?.toString(),
    );
  }

  final int id;
  final String name;
  final String? scientificName;
  final String? sourceUrl;
  final String? imageUrl;
  final String? type;
  final String? heightDescription;
  final double? heightMinimumMeters;
  final double? heightMaximumMeters;
  final String? width;
  final String? growth;
  final String? exposure;
  final String? hardiness;
  final String? hardinessLabel;
  final double? hardinessTemperatureCelsius;
  final String? ph;
  final String? soil;
  final String? watering;
  final String? floweringPeriod;
  final String? inflorescenceType;
  final String? plantingPeriod;
  final String? pruning;
  final String? pruningDescription;
  final String? pruningPeriod;
  final String? flowerScent;
  final String? color;
  final String? flowerBegin;
  final String? flowerEnd;
  final String? fruitEnd;
  final String? fruitBegin;
  final String? leavesEnd;
  final String? leavesBegin;
  final String? comment;
  final String? persistence;
  final String? foliageColor;
  final String? leavesDescription;
}

double? _parseDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) {
    final match = RegExp(
      r'-?\d+(?:[,.]\d+)?',
    ).firstMatch(value.replaceAll(',', '.'));
    return match == null ? null : double.tryParse(match.group(0)!);
  }
  return null;
}
