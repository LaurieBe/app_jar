import 'package:app_jar/plant.dart';
import 'package:flutter/material.dart';

class MyAreaPage extends StatelessWidget {
  const MyAreaPage({required this.plantList, super.key});

  final List<Plant> plantList;

  @override
  Widget build(BuildContext context) {
    final groupedPlants = <String, List<Plant>>{};
    final areaLabels = <String, String>{};

    for (final plant in plantList) {
      final area = plant.area?.trim();
      if (area == null || area.isEmpty) continue;

      final key = area.toLowerCase();
      areaLabels.putIfAbsent(key, () => area);
      groupedPlants.putIfAbsent(key, () => []).add(plant);
    }

    final areas = groupedPlants.entries.toList()
      ..sort((first, second) => areaLabels[first.key]!
          .toLowerCase()
          .compareTo(areaLabels[second.key]!.toLowerCase()));

    return Scaffold(
      appBar: AppBar(title: const Text('Zones')),
      body: areas.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Aucune zone renseignée pour vos plantes.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.separated(
              itemCount: areas.length,
              padding: const EdgeInsets.all(16),
              itemBuilder: (context, index) {
                final area = areas[index];
                final plants = area.value;

                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.place_outlined),
                    title: Text(areaLabels[area.key]!),
                    subtitle: Text(
                      '${plants.length} plante(s) : '
                      '${plants.map((plant) => plant.name).join(', ')}',
                    ),
                  ),
                );
              },
              separatorBuilder: (context, index) =>
                  const SizedBox(height: 8),
            ),
    );
  }
}
