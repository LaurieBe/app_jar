import 'dart:io';

import 'package:animations/animations.dart';
import 'package:app_jar/database_helper.dart';
import 'package:app_jar/plant_read_repository.dart';
import 'package:app_jar/plant_write_repository.dart';
import 'package:app_jar/zone.dart';
import 'package:app_jar/zone_detail_page.dart';
import 'package:app_jar/zone_form_page.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MyAreaPage extends StatefulWidget {
  const MyAreaPage({
    this.zones,
    this.individualsWithZones,
    this.active = true,
    super.key,
  });

  final List<Zone>? zones;
  final List<PlantIndividualWithZones>? individualsWithZones;
  final bool active;

  @override
  State<MyAreaPage> createState() => _MyAreaPageState();
}

class _MyAreaPageState extends State<MyAreaPage> {
  late Future<({List<Zone> zones, List<PlantIndividualWithZones> individuals})>
  _dataFuture;
  int _refreshCount = 0;

  @override
  void initState() {
    super.initState();
    _dataFuture = _loadData();
  }

  @override
  void didUpdateWidget(covariant MyAreaPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active && widget.active) {
      _refresh();
    }
  }

  Future<({List<Zone> zones, List<PlantIndividualWithZones> individuals})>
  _loadData() async {
    // If data is provided via constructor (tests), use it
    if (widget.zones != null && widget.individualsWithZones != null) {
      return (zones: widget.zones!, individuals: widget.individualsWithZones!);
    }
    // Otherwise, load from database
    final db = await DatabaseHelper().database;
    final repo = PlantReadRepository(db);
    final zones = await repo.loadZones();
    final individuals = await repo.loadIndividualsWithZones();
    return (zones: zones, individuals: individuals);
  }

  void _refresh() {
    setState(() {
      _refreshCount++;
      _dataFuture = _loadData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<
      ({List<Zone> zones, List<PlantIndividualWithZones> individuals})
    >(
      future: _dataFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: Text('Chargement...')));
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(child: Text('Erreur : ${snapshot.error}')),
          );
        }
        final data = snapshot.data!;
        return _buildContent(context, data.zones, data.individuals);
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    List<Zone> zones,
    List<PlantIndividualWithZones> individualsWithZones,
  ) {
    final indoorZones = zones.where((z) => z.setting == 'indoor').toList();
    final outdoorZones = zones.where((z) => z.setting == 'outdoor').toList();

    // Count individuals per zone
    final individualCountByZone = <int, int>{};
    final individualsWithoutZone = <PlantIndividualWithZones>[];
    for (final iwz in individualsWithZones) {
      if (iwz.zones.isEmpty) {
        individualsWithoutZone.add(iwz);
      } else {
        for (final zone in iwz.zones) {
          individualCountByZone[zone.id] =
              (individualCountByZone[zone.id] ?? 0) + 1;
        }
      }
    }

    final totalIndividuals = individualsWithZones.length;
    final totalZones = zones.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Zones'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showCreateZoneDialog(context),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => _refresh(),
          child: zones.isEmpty && individualsWithoutZone.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Aucune zone renseignée pour vos plantes.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    // Stats row
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        child: Row(
                          children: [
                            _StatChip(label: 'zones', value: totalZones),
                            const SizedBox(width: 8),
                            _StatChip(
                              label: 'plantes',
                              value: totalIndividuals,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Indoor section
                    if (indoorZones.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Indoor',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                '${indoorZones.length} zone(s)',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                      ...indoorZones.map(
                        (zone) => SliverToBoxAdapter(
                          child: _ZoneCard(
                            zone: zone,
                            refreshKey: _refreshCount,
                            individualCount:
                                individualCountByZone[zone.id] ?? 0,
                            allIndividuals: individualsWithZones,
                            onChanged: _refresh,
                          ),
                        ),
                      ),
                    ],
                    // Outdoor section
                    if (outdoorZones.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Outdoor',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                '${outdoorZones.length} zone(s)',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                      ...outdoorZones.map(
                        (zone) => SliverToBoxAdapter(
                          child: _ZoneCard(
                            zone: zone,
                            refreshKey: _refreshCount,
                            individualCount:
                                individualCountByZone[zone.id] ?? 0,
                            allIndividuals: individualsWithZones,
                            onChanged: _refresh,
                          ),
                        ),
                      ),
                    ],
                    // Sans zone section
                    if (individualsWithoutZone.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Text(
                            'Sans zone',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: _NoZoneCard(individuals: individualsWithoutZone),
                      ),
                    ],
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  ],
                ),
        ),
      ),
    );
  }

  void _showCreateZoneDialog(BuildContext context) async {
    final result = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const ZoneFormPage()));
    if (result == true) {
      _refresh();
    }
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$value',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoneCard extends StatelessWidget {
  const _ZoneCard({
    required this.zone,
    required this.refreshKey,
    required this.individualCount,
    required this.allIndividuals,
    required this.onChanged,
  });

  final Zone zone;
  final int refreshKey;
  final int individualCount;
  final List<PlantIndividualWithZones> allIndividuals;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // Get individuals for this zone
    final zoneIndividuals = allIndividuals
        .where((iwz) => iwz.zones.any((z) => z.id == zone.id))
        .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: OpenContainer(
        closedColor: colors.surfaceContainerLowest,
        closedElevation: 0,
        closedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        openBuilder: (context, closedContainer) {
          return ZoneDetailPage(
            zone: zone,
            individuals: zoneIndividuals,
            onChanged: onChanged,
          );
        },
        closedBuilder: (context, openContainer) {
          return InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: openContainer,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  _ZoneThumbnail(
                    key: ValueKey('zone-image-${zone.id}-$refreshKey'),
                    zoneId: zone.id,
                    setting: zone.setting,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          zone.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$individualCount individu(s)',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        if (zone.exposure != null &&
                            zone.exposure!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            zone.exposure!.join(', '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: colors.primary),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ZoneThumbnail extends StatefulWidget {
  const _ZoneThumbnail({
    super.key,
    required this.zoneId,
    required this.setting,
  });

  final int zoneId;
  final String setting;

  @override
  State<_ZoneThumbnail> createState() => _ZoneThumbnailState();
}

class _ZoneThumbnailState extends State<_ZoneThumbnail> {
  late Future<String?> _imagePathFuture;

  @override
  void initState() {
    super.initState();
    _imagePathFuture = _loadImagePath();
  }

  @override
  void didUpdateWidget(covariant _ZoneThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.zoneId != widget.zoneId) {
      _imagePathFuture = _loadImagePath();
    }
  }

  Future<String?> _loadImagePath() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('zone_image_${widget.zoneId}');
    if (path == null || path.isEmpty) return null;
    return File(path).existsSync() ? path : null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final placeholder = Icon(
      widget.setting == 'indoor' ? Icons.home_outlined : Icons.park_outlined,
      color: colors.onPrimaryContainer,
    );

    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: FutureBuilder<String?>(
          future: _imagePathFuture,
          builder: (context, snapshot) {
            final path = snapshot.data;
            if (path == null) return placeholder;
            return Image.file(
              File(path),
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => placeholder,
            );
          },
        ),
      ),
    );
  }
}

class _NoZoneCard extends StatelessWidget {
  const _NoZoneCard({required this.individuals});

  final List<PlantIndividualWithZones> individuals;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.help_outline, color: colors.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Text(
                    '${individuals.length} individu(s) sans zone',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...individuals
                  .take(5)
                  .map(
                    (iwz) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        iwz.individual.variety.name,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
              if (individuals.length > 5)
                Text(
                  '... et ${individuals.length - 5} autre(s)',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
