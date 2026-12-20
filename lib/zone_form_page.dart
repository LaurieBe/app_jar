import 'package:app_jar/database_helper.dart';
import 'package:app_jar/plant_write_repository.dart';
import 'package:app_jar/zone.dart';
import 'package:app_jar/zone_image_cache.dart';
import 'package:flutter/material.dart';

class ZoneFormPage extends StatefulWidget {
  const ZoneFormPage({this.zone, super.key});

  final Zone? zone;

  bool get isEditing => zone != null;

  @override
  State<ZoneFormPage> createState() => _ZoneFormPageState();
}

class _ZoneFormPageState extends State<ZoneFormPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  String _setting = 'outdoor';
  List<String> _exposure = [];
  List<String> _soilType = [];
  List<String> _soilPh = [];
  List<String> _soilMoisture = [];
  bool _hasAutomaticWatering = false;
  bool _isLoading = false;

  static const _exposureOptions = ['soleil', 'mi-ombre', 'ombre'];
  static const _soilTypeOptions = ['argileux', 'calcaire', 'limon', 'sableux'];
  static const _soilPhOptions = ['acide', 'neutre', 'basique'];
  static const _soilMoistureOptions = ['sec', 'frais', 'humide'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.zone?.name ?? '');
    _descriptionController = TextEditingController(
      text: widget.zone?.description ?? '',
    );
    _setting = widget.zone?.setting ?? 'outdoor';
    _exposure = List.of(widget.zone?.exposure ?? []);
    _soilType = List.of(widget.zone?.soilType ?? []);
    _soilPh = List.of(widget.zone?.soilPh ?? []);
    _soilMoisture = List.of(widget.zone?.soilMoisture ?? []);
    _hasAutomaticWatering = widget.zone?.hasAutomaticWatering == 1;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Modifier la zone' : 'Nouvelle zone'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nom de la zone',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Le nom est requis';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _setting,
                decoration: const InputDecoration(
                  labelText: 'Type de zone',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'indoor', child: Text('Indoor')),
                  DropdownMenuItem(value: 'outdoor', child: Text('Outdoor')),
                ],
                onChanged: (value) => setState(() => _setting = value!),
              ),
              const SizedBox(height: 16),
              _buildMultiSelect(
                label: 'Exposition',
                options: _exposureOptions,
                selected: _exposure,
                onChanged: (selected) => setState(() => _exposure = selected),
              ),
              const SizedBox(height: 16),
              _buildMultiSelect(
                label: 'Type de sol',
                options: _soilTypeOptions,
                selected: _soilType,
                onChanged: (selected) => setState(() => _soilType = selected),
              ),
              const SizedBox(height: 16),
              _buildMultiSelect(
                label: 'pH du sol',
                options: _soilPhOptions,
                selected: _soilPh,
                onChanged: (selected) => setState(() => _soilPh = selected),
              ),
              const SizedBox(height: 16),
              _buildMultiSelect(
                label: 'Humidité du sol',
                options: _soilMoistureOptions,
                selected: _soilMoisture,
                onChanged: (selected) =>
                    setState(() => _soilMoisture = selected),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Arrosage automatique'),
                value: _hasAutomaticWatering,
                onChanged: (value) =>
                    setState(() => _hasAutomaticWatering = value),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _isLoading ? null : _save,
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(widget.isEditing ? 'Enregistrer' : 'Créer la zone'),
              ),
              if (widget.isEditing) ...[
                const SizedBox(height: 16),
                _buildDeleteButton(),
              ],
            ],
          ),
        ),
      ),
    );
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
    final zone = widget.zone;
    if (zone == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cette zone ?'),
        content: Text(
          '« ${zone.name} » sera supprimée. Les individus associés seront dissociés.',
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
      await PlantWriteRepository(db).deleteZone(zone.id);
      ZoneImageCache.remove(zone.id);

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de supprimer cette zone.')),
        );
      }
    }
  }

  Widget _buildMultiSelect({
    required String label,
    required List<String> options,
    required List<String> selected,
    required ValueChanged<List<String>> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: options.map((option) {
            final isSelected = selected.contains(option);
            return FilterChip(
              label: Text(option),
              selected: isSelected,
              onSelected: (isNowSelected) {
                final newList = List<String>.of(selected);
                if (isNowSelected) {
                  newList.add(option);
                } else {
                  newList.remove(option);
                }
                onChanged(newList);
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final db = await DatabaseHelper().database;
      final repo = PlantWriteRepository(db);

      if (widget.isEditing) {
        await repo.updateZone(
          widget.zone!.id,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          setting: _setting,
          exposure: _exposure,
          soilType: _soilType,
          soilPh: _soilPh,
          soilMoisture: _soilMoisture,
          hasAutomaticWatering: _hasAutomaticWatering ? 1 : 0,
        );
      } else {
        await repo.createZone(
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          setting: _setting,
          exposure: _exposure,
          soilType: _soilType,
          soilPh: _soilPh,
          soilMoisture: _soilMoisture,
          hasAutomaticWatering: _hasAutomaticWatering ? 1 : 0,
        );
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ZoneNameExistsException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erreur : $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}
