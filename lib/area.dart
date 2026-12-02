//------------------------Areas Page------------------------

import 'package:app_jar/plant.dart';
import 'package:app_jar/widgets/characteristic_card.dart';
import 'package:flutter/material.dart';

class MyAreaPage extends StatelessWidget {
  const MyAreaPage({required this.plantList, super.key, required this.index});

  final List<Plant> plantList;
  final int index;

  @override
  Widget build(BuildContext context) {
    // Material is a conceptual piece of paper on which the UI appears.
    return Scaffold(
      /* appBar: AppBar(
        title: const Text('Zones'),
      ), */
      body: CustomScrollView (slivers: <Widget>[
          const SliverAppBar(
            pinned: true,
            expandedHeight: 250.0,
            flexibleSpace: FlexibleSpaceBar(
              title: Text('Demo'),
            ),
          ),
          SliverGrid.count(
            childAspectRatio: 4,
            crossAxisCount: 1,
                  children: [
                    CharacteristicCard(
                      label: 'Type',
                      value: 'type',
                      icon: Icons.category,
                    ),
                    CharacteristicCard(
                      label: 'Taille',
                      value: 'sizeAsText',
                      icon: Icons.height,
                    ),
                    CharacteristicCard(
                      label: 'Zone',
                      value: 'area',
                      icon: Icons.place,
                    ),
                    CharacteristicCard(
                      label: 'Couleur',
                      value: 'color',
                      icon: Icons.category,
                    ),
                    CharacteristicCard(
                      label: 'Feuillage',
                      value: 'leavesDescription',
                      icon: Icons.category,
                    ),
                    CharacteristicCard(
                      label: 'Persistance',
                      value: 'persistence',
                      icon: Icons.category,
                    ),
                    CharacteristicCard(
                      label: 'Wishlist',
                      value: 'wish',
                      icon: Icons.height,
                    ),
                    CharacteristicCard(
                      label: 'Feuillage',
                      value: 'leavesDescription',
                      icon: Icons.category,
                    ),
                    CharacteristicCard(
                      label: 'Persistance',
                      value: 'persistence',
                      icon: Icons.category,
                    ),
                    CharacteristicCard(
                      label: 'Wishlist',
                      value: 'wish',
                      icon: Icons.height,
                    ),
                  ],              
          ),
        ],      
      ),
    );
  }
}
