import 'dart:io';
import 'dart:math' as math;

import 'package:app_jar/database_helper.dart';
import 'package:app_jar/individual_picker_page.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_read_repository.dart';
import 'package:app_jar/plant_write_repository.dart';
import 'package:app_jar/plantpage.dart';
import 'package:app_jar/widgets/plant_row_thumbnail.dart';
import 'package:app_jar/zone.dart';
import 'package:app_jar/zone_form_page.dart';
import 'package:app_jar/zone_image_cache.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ZoneDetailPage extends StatefulWidget {
  const ZoneDetailPage({
    required this.zone,
    required this.individuals,
    this.onChanged,
    super.key,
  });

  final Zone zone;
  final List<PlantIndividualWithZones> individuals;
  final VoidCallback? onChanged;

  @override
  State<ZoneDetailPage> createState() => _ZoneDetailPageState();
}

class _ZoneDetailPageState extends State<ZoneDetailPage> {
  late Zone _zone;
  late List<PlantIndividualWithZones> _individuals;
  String? _zoneImagePath;

  @override
  void initState() {
    super.initState();
    _zone = widget.zone;
    _individuals = List.of(widget.individuals);
    _zoneImagePath = ZoneImageCache.cachedPath(_zone.id);
    _loadZoneImage();
  }

  Future<void> _loadZoneImage() async {
    final path = await ZoneImageCache.load(_zone.id);
    if (!mounted || path == _zoneImagePath) return;
    setState(() => _zoneImagePath = path);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        top: true,
        bottom: true,
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            _buildTitleHeader(context, _zone.name),
          ],
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              // Hero image
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  key: const ValueKey('zone-hero-image'),
                  height: 200,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(18),
                    image: _zoneImagePath != null
                        ? DecorationImage(
                            image: FileImage(File(_zoneImagePath!)),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _zoneImagePath == null
                      ? Icon(
                          _zone.setting == 'indoor'
                              ? Icons.home_outlined
                              : Icons.park_outlined,
                          size: 64,
                          color: colors.onPrimaryContainer,
                        )
                      : const Align(
                          alignment: Alignment.bottomRight,
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(
                              Icons.edit_outlined,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    key: const ValueKey('zone-setting-badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _zone.setting,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                  ),
                ),
              ),
              if (_zone.description != null) ...[
                const SizedBox(height: 8),
                Text(
                  _zone.description!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              // Growing conditions section
              _buildSection(context, 'Conditions de culture', [
                _InfoRow(
                  label: 'Exposition',
                  value: _zone.exposure?.join(', '),
                ),
                _InfoRow(
                  label: 'Type de sol',
                  value: _zone.soilType?.join(', '),
                ),
                _InfoRow(label: 'pH du sol', value: _zone.soilPh?.join(', ')),
                _InfoRow(
                  label: 'Humidité',
                  value: _zone.soilMoisture?.join(', '),
                ),
                _InfoRow(
                  label: 'Arrosage auto',
                  value: _zone.hasAutomaticWatering == null
                      ? null
                      : (_zone.hasAutomaticWatering == 1 ? 'Oui' : 'Non'),
                ),
              ]),
              const SizedBox(height: 24),
              // Individuals section
              _buildSection(context, 'Individus (${_individuals.length})', [
                if (_individuals.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Aucun individu dans cette zone.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  )
                else
                  ..._individuals.map(
                    (iwz) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: InkWell(
                        key: ValueKey('zone-individual-${iwz.individual.id}'),
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => _openPlant(iwz),
                        child: Row(
                          children: [
                            PlantRowThumbnail(
                              imageUrl: iwz.individual.variety.imageUrl,
                              width: 40,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    iwz.individual.variety.name,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                  if (iwz.individual.wish != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      iwz.individual.wish!,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: () => _unassignIndividual(iwz),
                              tooltip: 'Retirer de la zone',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: FilledButton.tonalIcon(
                    onPressed: _showAssignDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter un individu'),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null || !mounted) return;

    try {
      // Copy image to app's local storage
      final appDir = await getApplicationDocumentsDirectory();
      final extension = pickedFile.path.split('.').last;
      final fileName =
          'zone_${_zone.id}_${DateTime.now().millisecondsSinceEpoch}.$extension';
      final localPath = '${appDir.path}/$fileName';
      await File(pickedFile.path).copy(localPath);

      // Save path to shared preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('zone_image_${_zone.id}', localPath);
      ZoneImageCache.setPath(_zone.id, localPath);

      setState(() => _zoneImagePath = localPath);
      widget.onChanged?.call();

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Image mise à jour.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de charger l\'image.')),
        );
      }
    }
  }

  SliverPersistentHeader _buildTitleHeader(BuildContext context, String title) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final mediaQuery = MediaQuery.of(context);
    final expandedStyle = theme.textTheme.headlineSmall?.copyWith(
      color: colors.primary,
      fontWeight: FontWeight.w600,
    );
    final collapsedStyle = theme.textTheme.titleLarge?.copyWith(
      color: colors.primary,
      fontWeight: FontWeight.w600,
    );
    final effectiveExpandedStyle =
        expandedStyle ?? const TextStyle(fontSize: 24);
    final effectiveCollapsedStyle = collapsedStyle ?? effectiveExpandedStyle;
    final titleWidth = math
        .max(
          1.0,
          mediaQuery.size.width -
              mediaQuery.padding.horizontal -
              (2 * kToolbarHeight) -
              16,
        )
        .toDouble();
    final textPainter = TextPainter(
      text: TextSpan(text: title, style: effectiveExpandedStyle),
      textDirection: Directionality.of(context),
      textScaler: mediaQuery.textScaler,
    )..layout(maxWidth: titleWidth);
    final linePainter = TextPainter(
      text: TextSpan(text: 'Ag', style: effectiveExpandedStyle),
      textDirection: Directionality.of(context),
      textScaler: mediaQuery.textScaler,
    )..layout();
    final lineHeight = linePainter.height;
    final lineCount = math
        .max(1, textPainter.computeLineMetrics().length)
        .toInt();
    final expandedHeight = math
        .max(kToolbarHeight, textPainter.height + 16)
        .toDouble();

    return SliverPersistentHeader(
      pinned: true,
      delegate: _ZoneTitleHeaderDelegate(
        title: title,
        onBack: () => Navigator.of(context).pop(),
        onEdit: _editZone,
        backgroundColor: colors.surface,
        expandedStyle: effectiveExpandedStyle,
        collapsedStyle: effectiveCollapsedStyle,
        expandedHeight: expandedHeight,
        titleLineHeight: lineHeight,
        titleLineCount: lineCount,
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, List<Widget> rows) {
    final visibleRows = rows.where((row) {
      if (row is _InfoRow) {
        return row.value != null && row.value!.isNotEmpty;
      }
      return true;
    }).toList();
    if (visibleRows.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.onSurface,
            ),
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: colors.surfaceContainerLowest,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              for (var i = 0; i < visibleRows.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: colors.outlineVariant,
                  ),
                visibleRows[i],
              ],
            ],
          ),
        ),
      ],
    );
  }

  void _editZone() async {
    final result = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => ZoneFormPage(zone: _zone)));
    if (result != true || !mounted) return;

    // Reload the zone from DB
    final db = await DatabaseHelper().database;
    final readRepo = PlantReadRepository(db);
    final zones = await readRepo.loadZones();
    if (!mounted) return;

    final matchingZones = zones.where((z) => z.id == _zone.id).toList();
    if (matchingZones.isEmpty) {
      widget.onChanged?.call();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('« ${_zone.name} » a été supprimée.')),
      );
      return;
    }

    setState(() => _zone = matchingZones.first);
    widget.onChanged?.call();
  }

  void _openPlant(PlantIndividualWithZones iwz) {
    final plant = _plantFromIndividual(iwz);
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MyPlantPage(plantList: [plant], index: 0),
      ),
    );
  }

  void _unassignIndividual(PlantIndividualWithZones iwz) async {
    final db = await DatabaseHelper().database;
    final repo = PlantWriteRepository(db);
    await repo.unassignZone(iwz.individual.id, _zone.id);

    if (mounted) {
      setState(() {
        _individuals.removeWhere((i) => i.individual.id == iwz.individual.id);
      });
      widget.onChanged?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${iwz.individual.variety.name} retiré de la zone'),
        ),
      );
    }
  }

  void _showAssignDialog() async {
    final db = await DatabaseHelper().database;
    final readRepo = PlantReadRepository(db);
    final allIndividuals = await readRepo.loadIndividualsWithZones();

    // Filter out individuals already in this zone
    final availableIndividuals = allIndividuals.where((iwz) {
      return !iwz.zones.any((z) => z.id == _zone.id);
    }).toList();

    if (!mounted) return;

    if (availableIndividuals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tous les individus sont déjà dans cette zone.'),
        ),
      );
      return;
    }

    final selected = await Navigator.of(context)
        .push<List<PlantIndividualWithZones>>(
          MaterialPageRoute(
            builder: (_) =>
                IndividualPickerPage(individuals: availableIndividuals),
          ),
        );

    if (selected != null && selected.isNotEmpty && mounted) {
      await _assignIndividuals(selected);
    }
  }

  Future<void> _assignIndividuals(
    List<PlantIndividualWithZones> individuals,
  ) async {
    final db = await DatabaseHelper().database;
    final repo = PlantWriteRepository(db);
    for (final iwz in individuals) {
      await repo.assignZone(iwz.individual.id, _zone.id);
    }

    if (mounted) {
      setState(() {
        _individuals.addAll(individuals);
      });
      widget.onChanged?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${individuals.length} individu(s) ajouté(s) à la zone',
          ),
        ),
      );
    }
  }
}

Plant _plantFromIndividual(PlantIndividualWithZones iwz) {
  final individual = iwz.individual;
  final variety = individual.variety;
  return Plant(
    name: variety.name,
    scientificName: variety.scientificName,
    sourceUrl: variety.sourceUrl,
    imageUrl: variety.imageUrl,
    type: variety.type,
    heightDescription: variety.heightDescription,
    heightMinimumMeters: variety.heightMinimumMeters,
    heightMaximumMeters: variety.heightMaximumMeters,
    width: variety.width,
    growth: variety.growth,
    exposure: variety.exposure,
    soil: variety.soil,
    ph: variety.ph,
    watering: variety.watering,
    hardinessLabel: variety.hardinessLabel,
    hardinessTemperatureCelsius: variety.hardinessTemperatureCelsius,
    floweringPeriod: variety.floweringPeriod,
    inflorescenceType: variety.inflorescenceType,
    plantingPeriod: variety.plantingPeriod,
    pruning: variety.pruning,
    pruningDescription: variety.pruningDescription,
    pruningPeriod: variety.pruningPeriod,
    flowerScent: variety.flowerScent,
    hardiness: variety.hardiness,
    area: individual.area,
    color: variety.color,
    flowerBegin: variety.flowerBegin,
    flowerEnd: variety.flowerEnd,
    fruitEnd: variety.fruitEnd,
    fruitBegin: variety.fruitBegin,
    leavesEnd: variety.leavesEnd,
    leavesBegin: variety.leavesBegin,
    wish: individual.wish,
    comment: variety.comment,
    persistence: variety.persistence,
    foliageColor: variety.foliageColor,
    leavesDescription: variety.leavesDescription,
  );
}

class _ZoneTitleHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _ZoneTitleHeaderDelegate({
    required this.title,
    required this.onBack,
    required this.onEdit,
    required this.backgroundColor,
    required this.expandedStyle,
    required this.collapsedStyle,
    required this.expandedHeight,
    required this.titleLineHeight,
    required this.titleLineCount,
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback onEdit;
  final Color backgroundColor;
  final TextStyle expandedStyle;
  final TextStyle collapsedStyle;
  final double expandedHeight;
  final double titleLineHeight;
  final int titleLineCount;

  @override
  double get minExtent => kToolbarHeight;

  @override
  double get maxExtent => expandedHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final collapseRange = maxExtent - minExtent;
    final collapseProgress = collapseRange == 0
        ? 1.0
        : (shrinkOffset / collapseRange).clamp(0.0, 1.0).toDouble();
    final currentExtent = (maxExtent - shrinkOffset)
        .clamp(minExtent, maxExtent)
        .toDouble();
    final visibleLineCount = shrinkOffset == 0
        ? titleLineCount
        : ((currentExtent - 16) / titleLineHeight)
              .floor()
              .clamp(1, titleLineCount)
              .toInt();
    final titleStyle =
        TextStyle.lerp(expandedStyle, collapsedStyle, collapseProgress) ??
        collapsedStyle;

    return Material(
      key: const ValueKey('zone-title-header'),
      color: backgroundColor,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: kToolbarHeight,
            height: kToolbarHeight,
            child: IconButton(
              tooltip: 'Retour',
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  key: const ValueKey('zone-page-title'),
                  maxLines: visibleLineCount,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle,
                ),
              ),
            ),
          ),
          SizedBox(
            width: kToolbarHeight,
            height: kToolbarHeight,
            child: IconButton(
              tooltip: 'Modifier la zone',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _ZoneTitleHeaderDelegate oldDelegate) {
    return oldDelegate.title != title ||
        oldDelegate.onBack != onBack ||
        oldDelegate.onEdit != onEdit ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.expandedStyle != expandedStyle ||
        oldDelegate.collapsedStyle != collapsedStyle ||
        oldDelegate.expandedHeight != expandedHeight ||
        oldDelegate.titleLineHeight != titleLineHeight ||
        oldDelegate.titleLineCount != titleLineCount;
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (value == null || value!.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(color: colors.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value!,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
