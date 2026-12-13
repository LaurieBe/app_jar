import 'package:animations/animations.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_data.dart';
import 'package:app_jar/plantpage.dart';
import 'package:app_jar/widgets/plant_period_timeline.dart';
import 'package:app_jar/widgets/plant_row_thumbnail.dart';
import 'package:flutter/material.dart';

class PlantListView extends StatelessWidget {
  const PlantListView({
    required this.plantList,
    required this.emptyMessage,
    this.trailingBuilder,
    super.key,
  });

  final List<Plant> plantList;
  final String emptyMessage;
  final Widget Function(BuildContext, Plant)? trailingBuilder;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        PlantListSliver(
          plantList: plantList,
          emptyMessage: emptyMessage,
          trailingBuilder: trailingBuilder,
        ),
      ],
    );
  }
}

class PlantListSliver extends StatelessWidget {
  const PlantListSliver({
    required this.plantList,
    required this.emptyMessage,
    this.trailingBuilder,
    super.key,
  });

  final List<Plant> plantList;
  final String emptyMessage;
  final Widget Function(BuildContext, Plant)? trailingBuilder;

  @override
  Widget build(BuildContext context) {
    if (plantList.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: Text(emptyMessage)),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final plant = plantList[index];
          final area = plant.area?.trim();
          final hasArea = area != null && area.isNotEmpty;
          final floweringMonths = floweringMonthsForPeriod(
            _plantFloweringPeriod(plant),
          );
          final subtitleWidgets = [
            if (hasArea)
              Text(
                area,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            if (floweringMonths.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: hasArea ? 6 : 0),
                child: PlantMonthBars(
                  key: ValueKey('plant-flowering-bars-${plant.name}'),
                  months: floweringMonths,
                  monthKeyPrefix: 'flowering',
                  activeLabel: 'floraison',
                  inactiveLabel: 'hors floraison',
                ),
              ),
          ];
          final trailing =
              trailingBuilder?.call(context, plant) ??
              _PlantHardinessLabel(plant: plant);

          return _OpenContainerWrapper(
            plantList: plantList,
            index: index,
            closedChild: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 72,
                  child: PlantRowThumbnail(
                    key: ValueKey('plant-list-thumbnail-${plant.name}'),
                    imageUrl: plant.imageUrl,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(18),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(84, 12, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              plant.name,
                              key: ValueKey('plant-list-title-${plant.name}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                            if (subtitleWidgets.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              ...subtitleWidgets,
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      KeyedSubtree(
                        key: ValueKey('plant-list-trailing-${plant.name}'),
                        child: trailing,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }, childCount: plantList.length),
      ),
    );
  }
}

class _PlantHardinessLabel extends StatelessWidget {
  const _PlantHardinessLabel({required this.plant});

  static const _reservedWidth = 56.0;

  final Plant plant;

  @override
  Widget build(BuildContext context) {
    final hardiness =
        (plant.hardinessLabel?.isNotEmpty == true
                ? plant.hardinessLabel
                : plant.hardiness)
            ?.trim();
    final hasHardiness = hardiness != null && hardiness.isNotEmpty;

    return SizedBox(
      width: _reservedWidth,
      child: hasHardiness
          ? Text(
              hardiness,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            )
          : null,
    );
  }
}

String? _plantFloweringPeriod(Plant plant) {
  final period = plant.floweringPeriod?.trim();
  if (period != null && period.isNotEmpty) return period;

  final begin = plant.flowerBegin?.trim();
  final end = plant.flowerEnd?.trim();
  if (begin != null && begin.isNotEmpty && end != null && end.isNotEmpty) {
    return '$begin à $end';
  }
  return begin?.isNotEmpty == true
      ? begin
      : (end?.isNotEmpty == true ? end : null);
}

class _OpenContainerWrapper extends StatelessWidget {
  const _OpenContainerWrapper({
    required this.plantList,
    required this.index,
    required this.closedChild,
  });

  final List<Plant> plantList;
  final int index;
  final Widget closedChild;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: OpenContainer(
        closedColor: colors.surfaceContainerLowest,
        closedElevation: 0,
        closedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        openBuilder: (context, closedContainer) {
          return MyPlantPage(plantList: plantList, index: index);
        },
        closedBuilder: (context, openContainer) {
          return InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              FocusManager.instance.primaryFocus?.unfocus();
              openContainer();
            },
            child: closedChild,
          );
        },
      ),
    );
  }
}
