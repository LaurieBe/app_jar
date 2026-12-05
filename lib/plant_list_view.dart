import 'package:animations/animations.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plantpage.dart';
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

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          if (index.isOdd) {
            return const Divider(height: 1);
          }

          final plantIndex = index ~/ 2;
          final plant = plantList[plantIndex];
          final sizeAsText = plant.sizeLabel ?? '';
          return _OpenContainerWrapper(
            plantList: plantList,
            index: plantIndex,
            closedChild: ListTile(
              title: Text(plant.name),
              //subtitle: Text(plant.scientificName ?? ''),
              trailing:
                  trailingBuilder?.call(context, plant) ?? Text(sizeAsText),
            ),
          );
        },
        childCount: plantList.length * 2 - 1,
        semanticIndexCallback: (widget, index) =>
            index.isEven ? index ~/ 2 : null,
      ),
    );
  }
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
    return OpenContainer(
      openBuilder: (context, closedContainer) {
        return MyPlantPage(plantList: plantList, index: index);
      },
      closedBuilder: (context, openContainer) {
        return InkWell(onTap: openContainer, child: closedChild);
      },
    );
  }
}
