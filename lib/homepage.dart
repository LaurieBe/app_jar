import 'package:app_jar/area.dart';
import 'package:app_jar/admin_page.dart';
import 'package:app_jar/database_helper.dart';
import 'package:app_jar/model.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_event_page.dart';
import 'package:app_jar/plant_events.dart';
import 'package:app_jar/plant_read_repository.dart';
import 'package:app_jar/plantlistpage.dart';
import 'package:app_jar/zone.dart';
import 'package:app_jar/widgets/home_action_card.dart';
import 'package:app_jar/widgets/home_event_card.dart';
import 'package:app_jar/widgets/weather_alert_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  static final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  int _weatherRefreshKey = 0;

  @override
  Widget build(BuildContext context) {
    return Consumer<AppModel>(
      builder: (context, model, child) {
        final colors = Theme.of(context).colorScheme;
        final pages = [
          _HomeContent(
            plants: model.plantList,
            weatherRefreshKey: _weatherRefreshKey,
            onOpenAdmin: () {
              Navigator.of(context)
                  .push<void>(
                    MaterialPageRoute<void>(builder: (_) => const AdminPage()),
                  )
                  .then((_) {
                    if (!mounted) return;
                    setState(() {
                      _weatherRefreshKey++;
                    });
                  });
            },
            onOpenPlants: () => setState(() => _selectedIndex = 1),
            onOpenZones: () => setState(() => _selectedIndex = 2),
            packageInfo: HomePage._packageInfo,
          ),
          PlantListPage(
            plantList: model.plantList,
            onPlantSaved: model.addPlant,
            showBackButton: true,
          ),
          const _ZonesPageLoader(),
        ];

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: colors.surface,
            statusBarIconBrightness: Brightness.dark,
            systemNavigationBarColor: colors.surfaceContainerLowest,
            systemNavigationBarIconBrightness: Brightness.dark,
            systemNavigationBarContrastEnforced: false,
          ),
          child: PopScope<Object?>(
            canPop: _selectedIndex == 0,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop && _selectedIndex != 0) {
                setState(() {
                  _selectedIndex = 0;
                  _weatherRefreshKey++;
                });
              }
            },
            child: Scaffold(
              body: SizedBox.expand(
                child: IndexedStack(index: _selectedIndex, children: pages),
              ),
              bottomNavigationBar: ColoredBox(
                color: colors.surfaceContainerLowest,
                child: SafeArea(
                  top: false,
                  child: NavigationBarTheme(
                    data: NavigationBarThemeData(
                      iconTheme:
                          WidgetStateProperty.resolveWith<IconThemeData?>(
                            (states) => IconThemeData(
                              color: states.contains(WidgetState.selected)
                                  ? colors.onPrimaryContainer
                                  : colors.onSecondaryContainer,
                            ),
                          ),
                      labelTextStyle:
                          WidgetStateProperty.resolveWith<TextStyle?>(
                            (states) => Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: states.contains(WidgetState.selected)
                                      ? colors.onPrimaryContainer
                                      : colors.onSecondaryContainer,
                                ),
                          ),
                    ),
                    child: NavigationBar(
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: (index) {
                        setState(() {
                          _selectedIndex = index;
                          if (index == 0) _weatherRefreshKey++;
                        });
                      },
                      backgroundColor: colors.surfaceContainerLowest,
                      indicatorColor: colors.primaryContainer,
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.home_outlined),
                          selectedIcon: Icon(Icons.home),
                          label: 'Accueil',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.eco_outlined),
                          selectedIcon: Icon(Icons.eco),
                          label: 'Plantes',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.grid_view_outlined),
                          selectedIcon: Icon(Icons.grid_view_rounded),
                          label: 'Zones',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({
    required this.plants,
    required this.weatherRefreshKey,
    required this.onOpenAdmin,
    required this.onOpenPlants,
    required this.onOpenZones,
    required this.packageInfo,
  });

  final List<Plant> plants;
  final int weatherRefreshKey;
  final VoidCallback onOpenAdmin;
  final VoidCallback onOpenPlants;
  final VoidCallback onOpenZones;
  final Future<PackageInfo> packageInfo;

  void _openPlantEventPage(
    BuildContext context,
    PlantEventType eventType,
    List<Plant> eventPlants,
  ) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            PlantEventPage(eventType: eventType, plants: eventPlants),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final currentMonth = DateTime.now().month;
    final floweringPlants = plantsFloweringInMonth(plants, currentMonth);
    final pruningPlants = plantsToPruneInMonth(plants, currentMonth);

    return ColoredBox(
      color: colors.surface,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Lil'garden",
                        style: textTheme.labelLarge?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Bonjour !', style: textTheme.headlineLarge),
                      const SizedBox(height: 4),
                      Text(
                        'Que souhaitez-vous explorer ?',
                        style: textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Administration',
                  onPressed: onOpenAdmin,
                  icon: const Icon(Icons.settings_outlined),
                ),
              ],
            ),
            const SizedBox(height: 24),
            WeatherAlertCard(
              key: ValueKey(weatherRefreshKey),
              plants: plants,
              onConfigureLocation: onOpenAdmin,
            ),
            const SizedBox(height: 24),
            if (floweringPlants.isNotEmpty) ...[
              HomeEventCard(
                type: PlantEventType.flowering,
                plantCount: floweringPlants.length,
                onTap: () => _openPlantEventPage(
                  context,
                  PlantEventType.flowering,
                  floweringPlants,
                ),
              ),
              const SizedBox(height: 24),
            ],
            if (pruningPlants.isNotEmpty) ...[
              HomeEventCard(
                type: PlantEventType.pruning,
                plantCount: pruningPlants.length,
                onTap: () => _openPlantEventPage(
                  context,
                  PlantEventType.pruning,
                  pruningPlants,
                ),
              ),
              const SizedBox(height: 24),
            ],
            Text('Explorer', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 140,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                HomeActionCard(
                  title: 'Plantes',
                  subtitle: 'Parcourir votre collection',
                  icon: Icons.eco_outlined,
                  onTap: onOpenPlants,
                ),
                HomeActionCard(
                  title: 'Zones',
                  subtitle: 'Voir les plantes par espace',
                  icon: Icons.grid_view_outlined,
                  onTap: onOpenZones,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: FutureBuilder<PackageInfo>(
                future: packageInfo,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text(
                      'Version indisponible',
                      style: textTheme.labelSmall,
                    );
                  }
                  if (!snapshot.hasData) return const SizedBox.shrink();

                  final info = snapshot.data!;
                  return Text(
                    'v${info.version}+${info.buildNumber}',
                    style: textTheme.labelSmall,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZonesPageLoader extends StatelessWidget {
  const _ZonesPageLoader();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<
      ({List<Zone> zones, List<PlantIndividualWithZones> individuals})
    >(
      future: _loadZonesData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: Text('Chargement...'));
        }
        if (snapshot.hasError) {
          return Center(child: Text('Erreur : ${snapshot.error}'));
        }
        final data = snapshot.data!;
        return MyAreaPage(
          zones: data.zones,
          individualsWithZones: data.individuals,
        );
      },
    );
  }

  Future<({List<Zone> zones, List<PlantIndividualWithZones> individuals})>
  _loadZonesData() async {
    final db = await DatabaseHelper().database;
    final repo = PlantReadRepository(db);
    final zones = await repo.loadZones();
    final individuals = await repo.loadIndividualsWithZones();
    return (zones: zones, individuals: individuals);
  }
}
