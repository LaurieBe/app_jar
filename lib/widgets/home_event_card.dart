import 'package:app_jar/plant_events.dart';
import 'package:flutter/material.dart';

/// Carte d'événement du moment sur la home, du même gabarit que la carte
/// d'alerte de froid : fond coloré, icône, titre, sous-titre puis une ligne
/// d'action « Voir la liste » avec flèche.
class HomeEventCard extends StatelessWidget {
  const HomeEventCard({
    required this.type,
    required this.plantCount,
    required this.onTap,
    super.key,
  });

  final PlantEventType type;
  final int plantCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isFlowering = type == PlantEventType.flowering;
    final background = isFlowering
        ? colors.primaryFixed
        : colors.secondaryContainer;
    final content = isFlowering
        ? colors.onPrimaryContainer
        : colors.onSecondaryContainer;
    final title = isFlowering ? 'Floraisons du moment' : 'Tailles à faire';
    final subtitle = isFlowering
        ? '$plantCount plante${plantCount > 1 ? 's' : ''} en fleurs'
        : '$plantCount plante${plantCount > 1 ? 's' : ''} à tailler';

    return Card(
      key: ValueKey(isFlowering ? 'home-flowering-card' : 'home-pruning-card'),
      color: background,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isFlowering ? Icons.local_florist : Icons.content_cut,
                color: content,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: content,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: content.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Voir la liste',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: content,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: content,
                          size: 20,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
