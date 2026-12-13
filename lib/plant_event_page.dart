import 'package:animations/animations.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_events.dart';
import 'package:app_jar/plantpage.dart';
import 'package:app_jar/widgets/plant_row_thumbnail.dart';
import 'package:flutter/material.dart';

const _monthNames = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

/// Page listant les plantes concernées par un événement du moment
/// (floraisons ou tailles), à partir de la liste déjà filtrée par mois.
class PlantEventPage extends StatelessWidget {
  const PlantEventPage({
    required this.eventType,
    required this.plants,
    super.key,
  });

  final PlantEventType eventType;
  final List<Plant> plants;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final monthName = _monthNames[DateTime.now().month - 1];
    final title = eventType == PlantEventType.flowering
        ? 'Floraisons de $monthName'
        : 'Tailles de $monthName';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: plants.isEmpty
          ? Center(
              child: Text(
                'Rien à afficher.',
                style: theme.textTheme.bodyMedium,
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                for (var i = 0; i < plants.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: OpenContainer<void>(
                      closedColor: colors.surfaceContainerLowest,
                      closedElevation: 0,
                      closedShape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      openBuilder: (context, closedContainer) {
                        return MyPlantPage(plantList: plants, index: i);
                      },
                      closedBuilder: (context, openContainer) {
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: openContainer,
                          child: _PlantEventTile(
                            plant: plants[i],
                            showFloweringDetails:
                                eventType == PlantEventType.flowering,
                            showPruningAdvice:
                                eventType == PlantEventType.pruning,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
    );
  }
}

class _PlantEventTile extends StatelessWidget {
  const _PlantEventTile({
    required this.plant,
    required this.showFloweringDetails,
    required this.showPruningAdvice,
  });

  final Plant plant;
  final bool showFloweringDetails;
  final bool showPruningAdvice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final imageUrl = plant.imageUrl?.trim();
    final area = plant.area?.trim();
    final pruningSummary = showPruningAdvice ? plant.pruning?.trim() : null;
    final pruningDescription = showPruningAdvice
        ? plant.pruningDescription?.trim()
        : null;
    final floweringDetails = showFloweringDetails
        ? _floweringDetailsLine(plant)
        : null;

    // Zone + détails fusionnés sur 2 lignes fixes (bodySmall) : toutes les
    // tuiles de floraison ont la même hauteur, le surplus est ellipsé.
    final bodySmallStyle = theme.textTheme.bodySmall;
    final subtitleLineHeight =
        (bodySmallStyle?.fontSize ?? 12) * (bodySmallStyle?.height ?? 1.333);
    final description = [
      if (area != null && area.isNotEmpty) area,
      if (floweringDetails != null && floweringDetails.isNotEmpty)
        floweringDetails,
    ].join('\n');

    // Les tuiles de taille portent un long descriptif : vignette carrée à
    // côté du titre, descriptif complet sur toute la largeur en dessous.
    if (showPruningAdvice) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 56,
                  height: 56,
                  child: PlantRowThumbnail(
                    imageUrl: imageUrl,
                    width: 56,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        plant.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (area != null && area.isNotEmpty)
                        Text(
                          area,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: bodySmallStyle?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      if (pruningSummary != null && pruningSummary.isNotEmpty)
                        Text(
                          pruningSummary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: bodySmallStyle?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (pruningDescription != null && pruningDescription.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  pruningDescription,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
          ],
        ),
      );
    }

    return Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 72,
          child: PlantRowThumbnail(
            imageUrl: imageUrl,
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(14),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(84, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                plant.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (showFloweringDetails)
                SizedBox(
                  height: (subtitleLineHeight * 2).ceilToDouble(),
                  child: Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: bodySmallStyle?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                )
              else if (area != null && area.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    area,
                    style: bodySmallStyle?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Ligne « Rose · Parfumé · jusqu'à février » : couleur des fleurs, parfum
  /// puis fin de floraison, chaque information seulement si elle est connue.
  String? _floweringDetailsLine(Plant plant) {
    final color = plant.color?.trim();
    final scent = plant.flowerScent?.trim();
    final endLabel = _floweringEndLabel(plant);
    final parts = [
      if (color != null && color.isNotEmpty) color,
      if (scent != null && scent.isNotEmpty) scent,
      if (endLabel != null) endLabel,
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// « jusqu'à février » : depuis [Plant.flowerEnd] si renseigné, sinon
  /// déduit du dernier mois de la période de floraison (rien si la plante
  /// fleurit toute l'année).
  String? _floweringEndLabel(Plant plant) {
    final end = plant.flowerEnd?.trim();
    if (end != null && end.isNotEmpty) {
      return 'jusqu’à ${end[0].toLowerCase()}${end.substring(1)}';
    }

    final months = floweringMonthsForPlant(plant);
    if (months.isEmpty || months.length == 12) return null;

    int endMonth;
    if (months.contains(1) && months.contains(12)) {
      // Période qui boucle sur l'année (ex. novembre à février) : la fin est
      // le dernier mois du segment qui repart après janvier.
      var month = 1;
      while (months.contains(month + 1)) {
        month++;
      }
      endMonth = month;
    } else {
      endMonth = months.reduce(
        (first, second) => first > second ? first : second,
      );
    }
    return 'jusqu’à ${_monthNames[endMonth - 1]}';
  }
}
