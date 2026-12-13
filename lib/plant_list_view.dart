import 'package:animations/animations.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_data.dart';
import 'package:app_jar/plantpage.dart';
import 'package:app_jar/widgets/plant_period_timeline.dart';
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
            closedChild: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              leading: _PlantListThumbnail(plant: plant),
              title: Text(
                plant.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: subtitleWidgets.isEmpty
                  ? null
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: subtitleWidgets,
                    ),
              isThreeLine: subtitleWidgets.length > 1,
              trailing: trailing,
            ),
          );
        }, childCount: plantList.length),
      ),
    );
  }
}

class _PlantListThumbnail extends StatelessWidget {
  const _PlantListThumbnail({required this.plant});

  final Plant plant;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final imageUrl = plant.imageUrl?.trim();

    Widget placeholder() {
      return ColoredBox(
        color: colors.primaryContainer,
        child: Center(
          child: Icon(Icons.eco_outlined, color: colors.primary, size: 28),
        ),
      );
    }

    Widget image() {
      if (imageUrl == null || imageUrl.isEmpty) return placeholder();
      final imageUri = Uri.tryParse(imageUrl);
      if (imageUri == null ||
          !const {'http', 'https'}.contains(imageUri.scheme) ||
          imageUri.host.isEmpty) {
        return placeholder();
      }

      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        cacheWidth: 168,
        filterQuality: FilterQuality.low,
        loadingBuilder: (context, child, loadingProgress) =>
            loadingProgress == null ? child : placeholder(),
        errorBuilder: (context, error, stackTrace) => placeholder(),
      );
    }

    return ClipRRect(
      key: ValueKey('plant-list-thumbnail-${plant.name}'),
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(width: 56, height: 56, child: image()),
    );
  }
}

class _PlantHardinessLabel extends StatelessWidget {
  const _PlantHardinessLabel({required this.plant});

  static const _reservedWidth = 56.0;

  final Plant plant;

  @override
  Widget build(BuildContext context) {
    final hardiness = (plant.hardinessLabel?.isNotEmpty == true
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
