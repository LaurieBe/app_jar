//import 'dart:html';

// ignore_for_file: unused_local_variable

import 'package:app_jar/plant.dart';
import 'package:app_jar/widgets/characteristic_card.dart';
import 'package:flutter/material.dart';

class MyPlantPage extends StatelessWidget {
  const MyPlantPage({required this.plantList, required this.index, super.key});
  final List<Plant> plantList;
  final int index;

  @override
  Widget build(BuildContext context) {
    //String scientificName = plantList[index].scientificName ?? "";
    String name = plantList[index].name;

    return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () {
              Navigator.pop(context);
            },
            icon: const Icon(Icons.close),
          ),
          title: Text(name),
        ),
        body: Column(children: [
          Expanded(
            child: MyPlantCaracteristics(plantList: plantList, index: index),
          )
        ]));
  }
}

class MyPlantCaracteristics extends StatelessWidget {
  const MyPlantCaracteristics(
      {required this.plantList, required this.index, super.key});
  final List<Plant> plantList;
  final int index;

  @override
  Widget build(BuildContext context) {
    //preparation contenu
    String scientificName = plantList[index].scientificName ?? "";
    String type = plantList[index].type ?? "";
    final sizeAsText = plantList[index].sizeLabel ?? "";
    final imageUrl = plantList[index].imageUrl;
    String exposure = plantList[index].exposure ?? "";
    String hardiness = plantList[index].hardiness ?? "";
    String ph = plantList[index].ph ?? "";
    String soil = plantList[index].soil ?? "";
    String watering = plantList[index].watering ?? "";
    String area = plantList[index].area ?? "";
    String color = plantList[index].color ?? "";
    String flowerBegin = plantList[index].flowerBegin ?? "";
    String flowerEnd = plantList[index].flowerEnd ?? "";
    String fruitEnd = plantList[index].fruitEnd ?? "";
    String fruitBegin = plantList[index].fruitBegin ?? "";
    String leavesEnd = plantList[index].leavesEnd ?? "";
    String leavesBegin = plantList[index].leavesBegin ?? "";
    String wish = plantList[index].wish ?? "";
    String comment = plantList[index].comment ?? "";
    String persistence = plantList[index].persistence ?? "";
    String leavesDescription = plantList[index].leavesDescription ?? "";
    int nbColumn;
    if (MediaQuery.of(context).size.width < 600) {
      nbColumn = 1;
    } else {
      if (MediaQuery.of(context).size.width < 1200) {
        nbColumn = 3;
      } else {
        nbColumn = 4;
      }
    }

    //contenu
    return CustomScrollView(slivers: <Widget>[
      SliverPadding(
        padding: const EdgeInsets.all(20.0),
        sliver: SliverList(
          delegate: SliverChildListDelegate(<Widget>[
            if (imageUrl != null && imageUrl.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: double.infinity,
                    height: 220,
                    child: Image.network(
                      imageUrl,
                      key: const ValueKey('plant-thumbnail'),
                      fit: BoxFit.cover,
                      cacheWidth: 720,
                      filterQuality: FilterQuality.low,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Icon(Icons.image_not_supported_outlined),
                        );
                      },
                    ),
                  ),
                ),
              ),
            scientificName == ""
              ? const SizedBox(
                  height: 0,
                )
              : ListTile(
                title: Text(
                  scientificName,
                  style: const TextStyle(fontStyle: FontStyle.italic),
                ),
              ),
              const ListTile(
                title: Text('Description'),
              ),
              ListView(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                children: [
                  type == ""
                      ? const SizedBox(
                          height: 0,
                        )
                      : CharacteristicCard(
                          label: 'Type',
                          value: type,
                          minHeight: 80,
                          icon: Icons.category,
                        ),
                  sizeAsText == ""
                      ? const SizedBox(
                          height: 0,
                        )
                      : CharacteristicCard(
                          label: 'Taille',
                          value: sizeAsText,
                          minHeight: 80,
                          icon: Icons.height,
                        ),
                  area == ""
                      ? const SizedBox(
                          height: 0,
                        )
                      : CharacteristicCard(
                          label: 'Zone',
                          value: area,
                          minHeight: 80,
                          icon: Icons.place,
                        ),
                  color == ""
                      ? const SizedBox(
                          height: 0,
                        )
                      : CharacteristicCard(
                          label: 'Couleur',
                          value: color,
                          minHeight: 80,
                          icon: Icons.category,
                        ),
                  leavesDescription == ""
                      ? const SizedBox(
                          height: 0,
                        )
                      : CharacteristicCard(
                          label: 'Feuillage',
                          value: leavesDescription,
                          minHeight: 80,
                          icon: Icons.category,
                        ),
                  persistence == ""
                      ? const SizedBox(
                          height: 0,
                        )
                      : CharacteristicCard(
                          label: 'Persistance',
                          value: persistence,
                          minHeight: 80,
                          icon: Icons.category,
                        ),
                  wish == ""
                      ? const SizedBox(
                          height: 0,
                        )
                      : CharacteristicCard(
                          label: 'Wishlist',
                          value: wish,
                          minHeight: 80,
                          icon: Icons.height,
                        ),
                ],
              ),
              const ListTile(
                title: Text('Besoins'),
              ),
              ListView(
                physics: const NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                children: [
                  hardiness == ""
                      ? const SizedBox(
                          height: 0,
                        )
                      : CharacteristicCard(
                          label: 'Rusticité',
                          value: hardiness,
                          minHeight: 80,
                          icon: Icons.thermostat,
                        ),
                  exposure == ""
                      ? const SizedBox(
                          height: 0,
                        )
                      : CharacteristicCard(
                          label: 'Exposition',
                          value: exposure,
                          minHeight: 80,
                          icon: Icons.wb_sunny,
                        ),
                  soil == ""
                      ? const SizedBox(
                          height: 0,
                        )
                      : CharacteristicCard(
                          label: 'Sol',
                          value: soil,
                          minHeight: 80,
                          icon: Icons.public),
                  watering == ""
                      ? const SizedBox(
                          height: 0,
                        )
                      : CharacteristicCard(
                          label: 'Besoins en eau',
                          value: watering,
                          minHeight: 80,
                          icon: Icons.water_drop),
                  ph == ""
                      ? const SizedBox(
                          height: 0,
                        )
                      : CharacteristicCard(
                          label: 'pH',
                          value: ph,
                          minHeight: 80,
                          icon: Icons.moving),
                ],
              ),
              comment == ""
                  ? const SizedBox(
                      height: 0,
                    )
                  : ListTile(
                      title: const Text('Commentaire'),
                      subtitle: Text(comment),
                    ),
          ])
        )
      )
    ]);
  }
}

