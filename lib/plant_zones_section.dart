import 'package:app_jar/database_helper.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_read_repository.dart';
import 'package:app_jar/plant_write_repository.dart';
import 'package:app_jar/zone.dart';
import 'package:app_jar/zone_picker_page.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

class PlantZonesSection extends StatefulWidget {
  const PlantZonesSection({
    required this.plant,
    this.database,
    this.onChanged,
    super.key,
  });

  final Plant plant;
  final Database? database;
  final VoidCallback? onChanged;

  @override
  State<PlantZonesSection> createState() => _PlantZonesSectionState();
}

class _PlantZonesSectionState extends State<PlantZonesSection> {
  Database? _db;
  List<PlantIndividualWithZones> _individuals = [];
  List<Zone> _zones = [];
  int? _selectedIndividualId;
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _error;

  PlantIndividualWithZones? get _selectedIndividual {
    for (final individual in _individuals) {
      if (individual.individual.id == _selectedIndividualId) {
        return individual;
      }
    }
    return null;
  }

  Future<void> _loadData() async {
    final sourceUrl = widget.plant.sourceUrl?.trim();
    if (sourceUrl == null || sourceUrl.isEmpty || !mounted) return;
    if (_isLoading) return;

    setState(() => _isLoading = true);
    try {
      final db = widget.database ?? await DatabaseHelper().database;
      final readRepo = PlantReadRepository(db);
      final individuals = await readRepo.loadIndividualsWithZonesForSourceUrl(
        sourceUrl,
      );
      final zones = await readRepo.loadZones();
      if (!mounted) return;
      setState(() {
        _db = db;
        _individuals = individuals;
        _zones = zones;
        _hasLoaded = true;
        _error = null;
        if (individuals.length == 1) {
          _selectedIndividualId = individuals.first.individual.id;
        } else if (!individuals.any(
          (individual) => individual.individual.id == _selectedIndividualId,
        )) {
          _selectedIndividualId = null;
        }
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _hasLoaded = false;
        _isLoading = false;
        _error = 'Impossible de charger les zones.';
      });
    }
  }

  Future<Database> _getDatabase() async {
    return _db ?? (widget.database ?? await DatabaseHelper().database);
  }

  Future<void> _showZonePicker() async {
    final selected = _selectedIndividual;
    if (selected == null) return;
    final currentZoneIds = selected.zones.map((zone) => zone.id).toSet();
    final availableZones = _zones
        .where((zone) => !currentZoneIds.contains(zone.id))
        .toList();
    if (availableZones.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Toutes les zones sont déjà associées.'),
          ),
        );
      }
      return;
    }

    final selectedZones = await Navigator.of(context).push<List<Zone>>(
      MaterialPageRoute(builder: (_) => ZonePickerPage(zones: availableZones)),
    );
    if (selectedZones == null || selectedZones.isEmpty || !mounted) return;
    await _assignZones(selectedZones);
  }

  Future<void> _assignZones(List<Zone> zones) async {
    final selected = _selectedIndividual;
    if (selected == null) return;
    try {
      final db = await _getDatabase();
      final writeRepo = PlantWriteRepository(db);
      for (final zone in zones) {
        await writeRepo.assignZone(selected.individual.id, zone.id);
      }
      await _loadData();
      if (!mounted) return;
      widget.onChanged?.call();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Zones associées.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’associer les zones.')),
      );
    }
  }

  Future<void> _unassignZone(Zone zone) async {
    final selected = _selectedIndividual;
    if (selected == null) return;
    try {
      final db = await _getDatabase();
      await PlantWriteRepository(
        db,
      ).unassignZone(selected.individual.id, zone.id);
      await _loadData();
      if (!mounted) return;
      widget.onChanged?.call();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Zone retirée.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de retirer la zone.')),
      );
    }
  }

  Widget _buildContent() {
    if (_individuals.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Aucun individu associé à cette variété.'),
      );
    }
    final selected = _selectedIndividual;
    final currentZoneIds =
        selected?.zones.map((zone) => zone.id).toSet() ?? <int>{};
    final hasAvailableZones =
        selected != null &&
        _zones.any((zone) => !currentZoneIds.contains(zone.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_individuals.length > 1) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: DropdownButtonFormField<int>(
              key: const ValueKey('plant-individual-selector'),
              initialValue: selected?.individual.id,
              decoration: const InputDecoration(
                labelText: 'Individu',
                border: OutlineInputBorder(),
              ),
              items: _individuals.map((individual) {
                final id = individual.individual.id;
                return DropdownMenuItem<int>(
                  value: id,
                  child: Text('${individual.individual.variety.name} #$id'),
                );
              }).toList(),
              onChanged: (id) => setState(() => _selectedIndividualId = id),
            ),
          ),
        ],
        if (selected == null)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Sélectionne un individu pour gérer ses zones.'),
          )
        else ...[
          if (selected.zones.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Aucune zone associée.'),
            )
          else
            ...selected.zones.map(
              (zone) => ListTile(
                key: ValueKey('plant-zone-${zone.id}'),
                title: Text(zone.name),
                trailing: IconButton(
                  tooltip: 'Retirer de la zone',
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () => _unassignZone(zone),
                ),
              ),
            ),
          if (hasAvailableZones) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: FilledButton.tonalIcon(
                onPressed: _showZonePicker,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter une zone'),
              ),
            ),
          ],
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final sourceUrl = widget.plant.sourceUrl?.trim();
    if (sourceUrl == null || sourceUrl.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      margin: EdgeInsets.zero,
      child: ExpansionTile(
        key: const ValueKey('plant-zones-section'),
        title: const Text('Zones'),
        subtitle: Text(
          _hasLoaded ? '${_individuals.length} individu(s)' : 'Gérer les zones',
        ),
        onExpansionChanged: (expanded) {
          if (expanded && !_hasLoaded && !_isLoading) {
            _loadData();
          }
        },
        children: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  TextButton(
                    onPressed: _loadData,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            )
          else
            _buildContent(),
        ],
      ),
    );
  }
}
