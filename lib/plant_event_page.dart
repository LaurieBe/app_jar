import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_events.dart';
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
                    child: Card(
                      elevation: 0,
                      margin: EdgeInsets.zero,
                      color: colors.surfaceContainerLowest,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: _PlantEventTile(
                        plant: plants[i],
                        showPruningAdvice: eventType == PlantEventType.pruning,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _PlantEventTile extends StatelessWidget {
  const _PlantEventTile({required this.plant, required this.showPruningAdvice});

  final Plant plant;
  final bool showPruningAdvice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final imageUrl = plant.imageUrl?.trim();
    final area = plant.area?.trim();
    final pruningDescription = showPruningAdvice
        ? plant.pruningDescription?.trim()
        : null;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl != null && imageUrl.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 56,
                height: 56,
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  cacheWidth: 112,
                  filterQuality: FilterQuality.low,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Icon(Icons.image_not_supported_outlined),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plant.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (area != null && area.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      area,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                if (pruningDescription != null && pruningDescription.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      pruningDescription,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
