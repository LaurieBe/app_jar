import 'dart:io';

import 'package:app_jar/database_helper.dart';
import 'package:app_jar/individual_picker_page.dart';
import 'package:app_jar/plant_read_repository.dart';
import 'package:app_jar/plant_write_repository.dart';
import 'package:app_jar/widgets/plant_row_thumbnail.dart';
import 'package:app_jar/zone.dart';
import 'package:app_jar/zone_form_page.dart';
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
    _loadZoneImage();
  }

  Future<void> _loadZoneImage() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('zone_image_${_zone.id}');
    if (mounted && path != null && File(path).existsSync()) {
      setState(() => _zoneImagePath = path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Zones'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: _editZone,
            tooltip: 'Modifier la zone',
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            // Hero image
            GestureDetector(
              onTap: _pickImage,
              child: Container(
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
                    : Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.3),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: Align(
                          alignment: Alignment.bottomRight,
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Icon(
                              Icons.edit_outlined,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            // Name + badge
            Row(
              children: [
                Expanded(
                  child: Text(
                    _zone.name,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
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
              ],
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
              _InfoRow(label: 'Exposition', value: _zone.exposure?.join(', ')),
              _InfoRow(label: 'Type de sol', value: _zone.soilType?.join(', ')),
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
                isBadge: true,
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
                                  style: theme.textTheme.bodySmall?.copyWith(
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
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: _showAssignDialog,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un individu'),
              ),
            ]),
            const SizedBox(height: 24),
            _buildDeleteButton(),
          ],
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
      final fileName = 'zone_${_zone.id}_${DateTime.now().millisecondsSinceEpoch}.$extension';
      final localPath = '${appDir.path}/$fileName';
      await File(pickedFile.path).copy(localPath);

      // Save path to shared preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('zone_image_${_zone.id}', localPath);

      setState(() => _zoneImagePath = localPath);
      widget.onChanged?.call();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image mise à jour.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de charger l\'image.')),
        );
      }
    }
  }

  Widget _buildDeleteButton() {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _confirmAndDeleteZone,
        icon: const Icon(Icons.delete_outline),
        label: const Text('Supprimer cette zone'),
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.error,
          side: BorderSide(color: colors.error),
        ),
      ),
    );
  }

  void _confirmAndDeleteZone() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cette zone ?'),
        content: Text(
          '« ${_zone.name} » sera supprimée. Les individus associés seront dissociés.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final db = await DatabaseHelper().database;
      final repo = PlantWriteRepository(db);
      await repo.deleteZone(_zone.id);

      if (!mounted) return;
      widget.onChanged?.call();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('« ${_zone.name} » a été supprimée.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de supprimer cette zone.')),
      );
    }
  }

  Widget _buildSection(BuildContext context, String title, List<Widget> rows) {
    if (rows.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            color: colors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(children: rows),
          ),
        ),
      ],
    );
  }

  void _editZone() async {
    final result = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => ZoneFormPage(zone: _zone)));
    if (result == true && mounted) {
      // Reload the zone from DB
      final db = await DatabaseHelper().database;
      final readRepo = PlantReadRepository(db);
      final zones = await readRepo.loadZones();
      final updatedZone = zones.firstWhere((z) => z.id == _zone.id);
      setState(() => _zone = updatedZone);
      widget.onChanged?.call();
    }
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, this.value, this.isBadge = false});

  final String label;
  final String? value;
  final bool isBadge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (value == null || value!.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: isBadge
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: value == 'Oui'
                            ? colors.primaryContainer
                            : colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        value!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: value == 'Oui'
                              ? colors.onPrimaryContainer
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                : Text(value!, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
