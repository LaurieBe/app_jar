import 'dart:developer';
// /!\ unsupported by web app
import 'package:app_jar/area.dart';
import 'package:app_jar/model.dart';
import 'package:app_jar/plantlistpage.dart';
import 'package:app_jar/database_helper.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  static final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

  final filePicked = null;
  final fieldsDyn = null;

  //récupérer la liste de plantes à partir de la base SQLite

  @override
  Widget build(BuildContext context) {
    log('Build screen');

    return Consumer<AppModel>(builder: (context, model, child) {
      final textTheme = Theme.of(context).textTheme;

      //fonction de chargement depuis SQLite
      void loadFromDatabase() async {
        log('Chargement depuis SQLite...');
        try {
          final plants = await DatabaseHelper().loadPlantsFromDB();
          if (plants.isNotEmpty) {
            model.plantList = plants;
            model.notify();
            log('${plants.length} plantes chargées');
            const snackBar = SnackBar(
              content: Text('Plantes chargées depuis la base de données !'),
            );
            // ignore: use_build_context_synchronously
            ScaffoldMessenger.of(context).showSnackBar(snackBar);
          } else {
            log('Aucune plante trouvée en base');
          }
        } catch (e) {
          log('Erreur chargement SQLite : $e');
        }
      }

      //vérifier si la liste de plante est présente
      if (model.plantList.isNotEmpty) {
        log('Plant list ok ! first row : ');
        log(model.plantList[0].name);
        log(model.plantList[0].hardiness ?? 'no hardiness');
      } else {
        log('Chargement des plantes depuis la base de données');
        loadFromDatabase();
      }

      return Scaffold(
        appBar: AppBar(
          title: const Text("Lil'garden"),
          actions: <Widget>[
            IconButton(
              tooltip: 'Recharger',
              onPressed: loadFromDatabase,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  children: [
                    ListTile(
                      title: Text(
                        'Bonjour !',
                        style: textTheme.headlineLarge,
                      ),
                      subtitle: Text(
                        'Que souhaitez-vous explorer ?',
                        style: textTheme.bodyLarge,
                      ),
                    ),
                    _CollectionSummary(count: model.plantList.length),
                    ListTile(
                      title: Text(
                        'Explorer',
                        style: textTheme.titleLarge,
                      ),
                    ),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _HomeActionCard(
                          title: 'Plantes',
                          subtitle: 'Parcourir votre collection',
                          icon: Icons.local_florist_outlined,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PlantListPage(
                                  plantList: model.plantList,
                                  onPlantSaved: (plant) {
                                    final alreadyLoaded =
                                        model.plantList.any((existing) {
                                      return existing.sourceUrl ==
                                          plant.sourceUrl;
                                    });
                                    if (!alreadyLoaded) {
                                      model.plantList.add(plant);
                                      model.notify();
                                    }
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                        _HomeActionCard(
                          title: 'Zones',
                          subtitle: 'Voir les plantes par espace',
                          icon: Icons.map_outlined,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MyAreaPage(
                                  plantList: model.plantList,
                                  index: 1,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Center(
                child: FutureBuilder<PackageInfo>(
                  future: _packageInfo,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Text(
                        'Version indisponible',
                        style: textTheme.labelSmall,
                      );
                    }
                    if (!snapshot.hasData) {
                      return const SizedBox.shrink();
                    }

                    final packageInfo = snapshot.data!;
                    return Text(
                      'v${packageInfo.version}+${packageInfo.buildNumber}',
                      style: textTheme.labelSmall,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _CollectionSummary extends StatelessWidget {
  const _CollectionSummary({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Card.filled(
      child: ListTile(
        leading: const Icon(Icons.eco_outlined),
        title: const Text('Votre collection'),
        subtitle: Text('$count plantes disponibles'),
      ),
    );
  }
}

class _HomeActionCard extends StatelessWidget {
  const _HomeActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(
          
          children: [
            Icon(icon),
            Text(title),
            Text(subtitle),
            const Icon(Icons.arrow_forward_rounded),
          ],
        ),
      ),
    );
  }
}
