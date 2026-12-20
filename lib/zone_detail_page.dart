import 'package:app_jar/database_helper.dart';
import 'package:app_jar/plant_read_repository.dart';
import 'package:app_jar/plant_write_repository.dart';
import 'package:app_jar/zone.dart';
import 'package:flutter/material.dart';

class ZoneDetailPage extends StatefulWidget {
  const ZoneDetailPage({
    required this.zone,
    required this.individuals,
    super.key,
  });

  final Zone zone;
  final List<PlantIndividualWithZones> individuals;

  @override
  State<ZoneDetailPage> createState() => _ZoneDetailPageState();
}

class _ZoneDetailPageState extends State<ZoneDetailPage> {
  late Zone _zone;
  late List<PlantIndividualWithZones> _individuals;

  @override
  void initState() {
    super.initState();
    _zone = widget.zone;
    _individuals = List.of(widget.individuals);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildAppBar(context),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Hero placeholder
                Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    _zone.setting == 'indoor'
                        ? Icons.home_outlined
                        : Icons.park_outlined,
                    size: 64,
                    color: colors.onPrimaryContainer,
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
                            Container(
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
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: _showAssignDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter un individu'),
                  ),
                ]),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  SliverAppBar _buildAppBar(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: kToolbarHeight,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: const Text('Zones'),
    );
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

  void _unassignIndividual(PlantIndividualWithZones iwz) async {
    final db = await DatabaseHelper().database;
    final repo = PlantWriteRepository(db);
    await repo.unassignZone(iwz.individual.id, _zone.id);

    if (mounted) {
      setState(() {
        _individuals.removeWhere((i) => i.individual.id == iwz.individual.id);
      });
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

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter un individu'),
        content: SizedBox(
          width: double.maxFinite,
          child: availableIndividuals.isEmpty
              ? const Text('Tous les individus sont déjà dans cette zone.')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: availableIndividuals.length,
                  itemBuilder: (context, index) {
                    final iwz = availableIndividuals[index];
                    return ListTile(
                      leading: const Icon(Icons.eco_outlined),
                      title: Text(iwz.individual.variety.name),
                      subtitle: iwz.individual.wish != null
                          ? Text(iwz.individual.wish!)
                          : null,
                      onTap: () {
                        Navigator.of(context).pop();
                        _assignIndividual(iwz);
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }

  void _assignIndividual(PlantIndividualWithZones iwz) async {
    final db = await DatabaseHelper().database;
    final repo = PlantWriteRepository(db);
    await repo.assignZone(iwz.individual.id, _zone.id);

    if (mounted) {
      setState(() {
        _individuals.add(iwz);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${iwz.individual.variety.name} ajouté à la zone'),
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
