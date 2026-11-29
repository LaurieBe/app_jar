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

      //Ancienne fonction de récupération du fichier CSV (optionnel, pour compatibilité)
      // Fonction désactivée - file_picker supprimé pour compatibilité Android
      /*
      void pickFile() async {
        log('starting to pick file...');
        // opens storage to pick files and the picked file or files
        // are assigned into filePicked and if no file is chosen filePicked is null.
        final filePicked =
            await FilePicker.platform.pickFiles(allowMultiple: false);
        // if no file is picked
        if (filePicked == null) {
          return log('no file chosen');
        } else {
          final path = filePicked.files.first.path;
          log('path : $path');

          if (path == null) {
            return log('no path given');
          } else {
            log('opening file...');
            final input = File(path).openRead();
            List<List<dynamic>> fieldsDyn = await input
                .transform(utf8.decoder)
                .transform(const CsvToListConverter(fieldDelimiter: ';'))
                .toList();

            //définir les colonnes correspondant à chacun des champs de plant et en faire une liste
            for (List<dynamic> line in fieldsDyn) {
              //préparation du champ size
              num? size = line[20] is num ? line[20] : null;

              //préparation champ hardiness
              String? hardiness;
              if (line[7] is num) {
                hardiness = line[7].toString();
              } else {
                hardiness = line[7];
              }

              // remplissage de la liste de plantes
              log('filing plant list...');
              model.plantList.add(Plant(
                name: line[0],
                size: size?.toDouble(),
                scientificName: line[1],
                exposure: line[3],
                soil: line[4],
                ph: line[5],
                watering: line[6],
                hardiness: hardiness,
                type: line[8],
                area: line[38],
                color: line[9],
                flowerBegin: line[10],
                flowerEnd: line[11],
                fruitEnd: line[13],
                fruitBegin: line[12],
                leavesEnd: line[15],
                leavesBegin: line[14],
                wish: line[16],
                comment: line[17],
                persistence: line[19],
                leavesDescription: line[18],
              ));
            }
            model.notify();
            log('Plant list ok !');
            const snackBar = SnackBar(
              content: Text('Liste téléchargée !'),
            );
            // ignore: use_build_context_synchronously
            ScaffoldMessenger.of(context).showSnackBar(snackBar);
          }
        }
      }
      */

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
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      Text(
                        'Bonjour !',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Que souhaitez-vous explorer ?',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 24),
                      _CollectionSummary(count: model.plantList.length),
                      const SizedBox(height: 28),
                      Text(
                        'Explorer',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _HomeActionCard(
                              title: 'Plantes',
                              subtitle: 'Parcourir votre collection',
                              icon: Icons.local_florist_outlined,
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              foregroundColor: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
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
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _HomeActionCard(
                              title: 'Zones',
                              subtitle: 'Voir les plantes par espace',
                              icon: Icons.map_outlined,
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .secondaryContainer,
                              foregroundColor: Theme.of(context)
                                  .colorScheme
                                  .onSecondaryContainer,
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
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 8),
                child: FutureBuilder<PackageInfo>(
                  future: _packageInfo,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Text(
                        'Version indisponible',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const SizedBox(height: 14);
                    }

                    final packageInfo = snapshot.data!;
                    return Text(
                      'v${packageInfo.version}+${packageInfo.buildNumber}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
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
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.eco_outlined,
              color: colors.onPrimaryContainer,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Votre collection',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '$count plantes disponibles',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeActionCard extends StatelessWidget {
  const _HomeActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 190,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 30, color: foregroundColor),
                const Spacer(),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: foregroundColor,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: foregroundColor,
                      ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: foregroundColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
