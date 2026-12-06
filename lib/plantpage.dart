import 'package:flutter/material.dart';

import 'plant.dart';
import 'widgets/plant_thumbnail.dart';

class MyPlantPage extends StatelessWidget {
  const MyPlantPage({super.key, required this.plantList, required this.index});

  final List<Plant> plantList;
  final int index;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: colors.surface,
        elevation: 0,
        leadingWidth: 150,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: TextButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Mes plantes'),
          style: TextButton.styleFrom(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 12),
          ),
        ),
      ),
      body: MyPlantCaracteristics(plantList: plantList, index: index),
    );
  }
}

class MyPlantCaracteristics extends StatelessWidget {
  const MyPlantCaracteristics({
    super.key,
    required this.plantList,
    required this.index,
  });

  final List<Plant> plantList;
  final int index;

  @override
  Widget build(BuildContext context) {
    final plant = plantList[index];
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final imageUrl = _clean(plant.imageUrl);
    final scientificName = _clean(plant.scientificName);
    final area = _clean(plant.area);
    final comment = _clean(plant.comment);
    final type = _clean(plant.type);
    final height = _clean(plant.sizeLabel);
    final width = _clean(plant.width);
    final growth = _clean(plant.growth);

    final metrics = <_PlantMetric>[
      if (height != null) _PlantMetric('Hauteur', height),
      if (width != null) _PlantMetric('Largeur', width),
      if (growth != null) _PlantMetric('Croissance', growth),
    ];

    final sections = <Widget?>[
      _buildSection(context, 'Description', [
        if (type != null) _PlantInfoRow(label: 'Type', value: type),
        if (comment != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(comment, style: theme.textTheme.bodyMedium),
          ),
      ]),
      _buildSection(
        context,
        'Conditions de culture',
        _buildRows([
          _PlantField('Exposition', plant.exposure),
          _PlantField('Rusticité', plant.hardiness),
          _PlantField('Type de sol', plant.soil),
          _PlantField('pH du sol', plant.ph),
          _PlantField('Arrosage', plant.watering),
        ]),
      ),
      _buildSection(
        context,
        'Feuillage et floraison',
        _buildRows([
          _PlantField('Description du feuillage', plant.leavesDescription),
          _PlantField('Persistance', plant.persistence),
          _PlantField('Couleur du feuillage', plant.foliageColor),
          _PlantField('Couleur des fleurs', plant.color),
          _PlantField('Période de floraison', plant.floweringPeriod),
          _PlantField('Début de floraison', plant.flowerBegin),
          _PlantField('Fin de floraison', plant.flowerEnd),
          _PlantField('Type d’inflorescence', plant.inflorescenceType),
          _PlantField('Début de fructification', plant.fruitBegin),
          _PlantField('Fin de fructification', plant.fruitEnd),
          _PlantField('Début du feuillage', plant.leavesBegin),
          _PlantField('Fin du feuillage', plant.leavesEnd),
        ]),
      ),
      _buildSection(
        context,
        'Plantation et entretien',
        _buildRows([
          _PlantField('Période de plantation', plant.plantingPeriod),
          _PlantField('Taille', plant.pruning),
          _PlantField('Période de taille', plant.pruningPeriod),
          _PlantField('Conseils de taille', plant.pruningDescription),
        ]),
      ),
      _buildSection(
        context,
        'Ma plante',
        _buildRows([
          _PlantField('Souhait', plant.wish),
          _PlantField('Source', plant.sourceUrl),
          _PlantField('URL de l’image', plant.imageUrl),
        ]),
      ),
    ];

    return SafeArea(
      top: false,
      bottom: true,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (imageUrl != null) PlantThumbnail(imageUrl: imageUrl),
                Text(
                  plant.name,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (scientificName != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      scientificName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                if (area != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 20),
                    child: Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 18,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            area,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  const SizedBox(height: 20),
                if (metrics.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Row(
                      children: [
                        for (var i = 0; i < metrics.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(child: _MetricCard(metric: metrics[i])),
                        ],
                      ],
                    ),
                  ),
                for (final section in sections)
                  if (section != null) section,
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget? _buildSection(BuildContext context, String title, List<Widget> rows) {
    if (rows.isEmpty) return null;

    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(title, style: theme.textTheme.titleMedium),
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
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: colors.outlineVariant,
                    ),
                  rows[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildRows(List<_PlantField> fields) {
    final rows = <Widget>[];
    for (final field in fields) {
      final value = _clean(field.value);
      if (value != null) {
        rows.add(_PlantInfoRow(label: field.label, value: value));
      }
    }
    return rows;
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.metric});

  final _PlantMetric metric;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            metric.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            metric.value.trim(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlantInfoRow extends StatelessWidget {
  const _PlantInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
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
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlantMetric {
  const _PlantMetric(this.label, this.value);

  final String label;
  final String value;
}

class _PlantField {
  const _PlantField(this.label, this.value);

  final String label;
  final String? value;
}

String? _clean(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
