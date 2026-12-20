import 'package:app_jar/zone.dart';
import 'package:flutter/material.dart';

class ZonePickerPage extends StatefulWidget {
  const ZonePickerPage({
    required this.zones,
    this.initialSelectedZoneIds,
    super.key,
  });

  final List<Zone> zones;
  final Set<int>? initialSelectedZoneIds;

  bool get _isEditing => initialSelectedZoneIds != null;

  @override
  State<ZonePickerPage> createState() => _ZonePickerPageState();
}

class _ZonePickerPageState extends State<ZonePickerPage> {
  late final Set<int> _selectedIds;

  @override
  void initState() {
    super.initState();
    _selectedIds = Set<int>.of(widget.initialSelectedZoneIds ?? const <int>{});
  }

  void _toggleSelection(int zoneId) {
    setState(() {
      if (!_selectedIds.add(zoneId)) {
        _selectedIds.remove(zoneId);
      }
    });
  }

  void _confirmSelection() {
    if (_selectedIds.isEmpty && !widget._isEditing) return;
    final selected = widget.zones
        .where((zone) => _selectedIds.contains(zone.id))
        .toList();
    Navigator.of(context).pop(selected);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Associer des zones'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: widget.zones.isEmpty
                  ? const Center(child: Text('Aucune zone disponible.'))
                  : ListView.builder(
                      itemCount: widget.zones.length,
                      itemBuilder: (context, index) {
                        final zone = widget.zones[index];
                        return CheckboxListTile(
                          value: _selectedIds.contains(zone.id),
                          onChanged: (_) => _toggleSelection(zone.id),
                          title: Text(zone.name),
                          subtitle: Text(zone.setting),
                          controlAffinity: ListTileControlAffinity.leading,
                        );
                      },
                    ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.outlineVariant)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _selectedIds.isEmpty && !widget._isEditing
                      ? null
                      : _confirmSelection,
                  icon: const Icon(Icons.add),
                  label: Text(
                    _selectedIds.isEmpty
                        ? (widget._isEditing ? 'Enregistrer' : 'Associer')
                        : 'Associer ${_selectedIds.length} zone(s)',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
