import 'package:app_jar/database_helper.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_read_repository.dart';
import 'package:app_jar/plant_write_repository.dart';
import 'package:app_jar/zone.dart';
import 'package:app_jar/zone_picker_page.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

class PlantZoneAssociationRow extends StatefulWidget {
  const PlantZoneAssociationRow({
    required this.plant,
    this.database,
    this.onChanged,
    super.key,
  });

  final Plant plant;
  final Database? database;
  final VoidCallback? onChanged;

  @override
  State<PlantZoneAssociationRow> createState() =>
      _PlantZoneAssociationRowState();
}

class _PlantZoneAssociationRowState extends State<PlantZoneAssociationRow> {
  Database? _db;
  List<Zone> _associatedZones = [];
  List<Zone> _allZones = [];
  bool _isLoading = false;
  String? _error;

  String? get _sourceUrl => widget.plant.sourceUrl?.trim();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant PlantZoneAssociationRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plant.sourceUrl != widget.plant.sourceUrl) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    final sourceUrl = _sourceUrl;
    if (sourceUrl == null || sourceUrl.isEmpty || _isLoading) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final db = widget.database ?? await DatabaseHelper().database;
      final readRepo = PlantReadRepository(db);
      final individuals = await readRepo.loadIndividualsWithZonesForSourceUrl(
        sourceUrl,
      );
      final allZones = await readRepo.loadZones();
      final zonesById = <int, Zone>{};
      for (final individual in individuals) {
        for (final zone in individual.zones) {
          zonesById[zone.id] = zone;
        }
      }
      final associatedZones = zonesById.values.toList()
        ..sort((first, second) => first.id.compareTo(second.id));

      if (!mounted) return;
      setState(() {
        _db = db;
        _associatedZones = associatedZones;
        _allZones = allZones;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Impossible de charger les zones.';
      });
    }
  }

  Future<Database> _getDatabase() async {
    return _db ?? (widget.database ?? await DatabaseHelper().database);
  }

  Future<void> _showZonePicker() async {
    if (_isLoading) return;
    if (_error != null) {
      await _loadData();
      return;
    }

    final sourceUrl = _sourceUrl;
    if (sourceUrl == null || sourceUrl.isEmpty) return;

    final currentZoneIds = _associatedZones.map((zone) => zone.id).toSet();
    final selectedZones = await Navigator.of(context).push<List<Zone>>(
      MaterialPageRoute(
        builder: (_) => ZonePickerPage(
          zones: _allZones,
          initialSelectedZoneIds: currentZoneIds,
        ),
      ),
    );
    if (selectedZones == null || !mounted) return;
    await _synchronizeZones(sourceUrl, selectedZones);
  }

  Future<void> _synchronizeZones(
    String sourceUrl,
    List<Zone> selectedZones,
  ) async {
    final selectedIds = selectedZones.map((zone) => zone.id).toSet();
    final currentIds = _associatedZones.map((zone) => zone.id).toSet();
    if (selectedIds.length == currentIds.length &&
        selectedIds.containsAll(currentIds)) {
      return;
    }

    try {
      final db = await _getDatabase();
      final writeRepo = PlantWriteRepository(db);
      for (final zone in _associatedZones) {
        if (!selectedIds.contains(zone.id)) {
          await writeRepo.unassignZoneFromPlant(sourceUrl, zone.id);
        }
      }
      for (final zone in selectedZones) {
        if (!currentIds.contains(zone.id)) {
          await writeRepo.assignZoneToPlant(sourceUrl, zone.id);
        }
      }

      await _loadData();
      if (!mounted) return;
      widget.onChanged?.call();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Zones mises à jour.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de modifier les zones.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sourceUrl = _sourceUrl;
    if (sourceUrl == null || sourceUrl.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              'Zone associée',
              style: theme.textTheme.bodySmall?.copyWith(color: colors.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: _isLoading
                ? Text(
                    'Chargement...',
                    textAlign: TextAlign.end,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  )
                : InkWell(
                    key: const ValueKey('edit-plant-zones'),
                    onTap: _showZonePicker,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: _error != null
                          ? Text(
                              _error!,
                              textAlign: TextAlign.end,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.error,
                              ),
                            )
                          : _associatedZones.isEmpty
                          ? Text(
                              'Aucune zone associée.',
                              textAlign: TextAlign.end,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            )
                          : Wrap(
                              alignment: WrapAlignment.end,
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final zone in _associatedZones)
                                  Chip(
                                    key: ValueKey('plant-zone-chip-${zone.id}'),
                                    backgroundColor: colors.secondaryContainer,
                                    side: BorderSide.none,
                                    elevation: 0,
                                    label: Text(
                                      zone.name,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: colors.onSecondaryContainer,
                                          ),
                                    ),
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    visualDensity: VisualDensity.compact,
                                  ),
                              ],
                            ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
