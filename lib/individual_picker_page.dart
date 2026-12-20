import 'package:app_jar/plant_read_repository.dart';
import 'package:flutter/material.dart';

class IndividualPickerPage extends StatefulWidget {
  const IndividualPickerPage({required this.individuals, super.key});

  final List<PlantIndividualWithZones> individuals;

  @override
  State<IndividualPickerPage> createState() => _IndividualPickerPageState();
}

class _IndividualPickerPageState extends State<IndividualPickerPage> {
  final TextEditingController _searchController = TextEditingController();
  final Set<int> _selectedIds = {};
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<PlantIndividualWithZones> get _filteredIndividuals {
    if (_query.isEmpty) return widget.individuals;
    final q = _query.toLowerCase();
    return widget.individuals.where((iwz) {
      final name = iwz.individual.variety.name.toLowerCase();
      final wish = (iwz.individual.wish ?? '').toLowerCase();
      return name.contains(q) || wish.contains(q);
    }).toList();
  }

  void _toggleSelection(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _confirmSelection() async {
    if (_selectedIds.isEmpty) return;
    final selected = widget.individuals
        .where((iwz) => _selectedIds.contains(iwz.individual.id))
        .toList();
    Navigator.of(context).pop(selected);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredIndividuals;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajouter des individu(s)'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Rechercher une plante...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: colors.surfaceContainerHighest,
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            // Selected count info
            if (_selectedIds.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, size: 16, color: colors.primary),
                    const SizedBox(width: 4),
                    Text(
                      '${_selectedIds.length} sélectionnée(s)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 1),
            // List
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        _query.isEmpty
                            ? 'Aucun individu disponible.'
                            : 'Aucun résultat pour "$_query".',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final iwz = filtered[index];
                        final isSelected = _selectedIds.contains(
                          iwz.individual.id,
                        );
                        return CheckboxListTile(
                          value: isSelected,
                          onChanged: (_) => _toggleSelection(iwz.individual.id),
                          secondary: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.eco_outlined,
                              size: 20,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          title: Text(iwz.individual.variety.name),
                          subtitle: iwz.individual.wish != null
                              ? Text(iwz.individual.wish!)
                              : null,
                          controlAffinity: ListTileControlAffinity.leading,
                        );
                      },
                    ),
            ),
            // Bottom action button
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.outlineVariant)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _selectedIds.isEmpty ? null : _confirmSelection,
                  icon: const Icon(Icons.add),
                  label: Text(
                    _selectedIds.isEmpty
                        ? 'Ajouter des plantes'
                        : 'Ajouter ${_selectedIds.length} plante(s)',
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
