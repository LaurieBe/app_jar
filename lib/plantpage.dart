import 'dart:math' as math;
import 'dart:developer' as developer;

import 'package:app_jar/database_helper.dart';
import 'package:app_jar/model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'plant.dart';
import 'plant_data.dart';
import 'plant_zones_section.dart';
import 'widgets/plant_period_timeline.dart';
import 'widgets/plant_thumbnail.dart';

class MyPlantPage extends StatelessWidget {
  const MyPlantPage({super.key, required this.plantList, required this.index});

  final List<Plant> plantList;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: MyPlantCaracteristics(
        plantList: plantList,
        index: index,
        showTitleHeader: true,
        zonesSection: PlantZonesSection(plant: plantList[index]),
      ),
    );
  }
}

class MyPlantCaracteristics extends StatelessWidget {
  const MyPlantCaracteristics({
    super.key,
    required this.plantList,
    required this.index,
    this.showTitleHeader = false,
    this.zonesSection,
  });

  final List<Plant> plantList;
  final int index;
  final bool showTitleHeader;
  final Widget? zonesSection;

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
    final height = _clean(plant.heightDescription);
    final width = _clean(plant.width);
    final hardiness = _clean(plant.hardinessLabel);
    final exposure = _clean(plant.exposure);
    final floweringPeriod = _clean(plant.floweringPeriod);
    final floweringMonths = floweringMonthsForPeriod(floweringPeriod);
    final flowerDates = [
      _clean(plant.flowerBegin),
      _clean(plant.flowerEnd),
    ].whereType<String>().join(' à ');
    final timelineMonths = floweringMonths.isNotEmpty
        ? floweringMonths
        : floweringMonthsForPeriod(flowerDates);
    final timelineLabel = floweringMonths.isNotEmpty
        ? floweringPeriod
        : _clean(flowerDates);
    final pruningPeriod = _clean(plant.pruningPeriod);
    final pruningMonths = floweringMonthsForPeriod(pruningPeriod);
    final pruningDescription = _clean(plant.pruningDescription);

    final metrics = <_PlantMetric>[
      if (height != null || width != null)
        _PlantMetric('Taille', '${height ?? '—'} x ${width ?? '—'}'),
      if (hardiness != null) _PlantMetric('Rusticité', hardiness),
      if (exposure != null) _PlantMetric('Exposition', exposure),
    ];

    final sections = <Widget?>[
      _buildSection(context, 'Description', [
        if (scientificName != null)
          _PlantInfoRow(
            label: 'Nom scientifique',
            value: scientificName,
            valueStyle: theme.textTheme.bodyMedium?.copyWith(
              fontStyle: FontStyle.italic,
            ),
          ),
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
          if (hardiness == null) _PlantField('Rusticité', plant.hardiness),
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
          _PlantField('Parfum', plant.flowerScent),
          if (timelineMonths.isEmpty)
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
          if (pruningMonths.isEmpty)
            _PlantField('Période de taille', plant.pruningPeriod),
          if (plant.pruning != null || pruningDescription != null)
            _PlantAdviceBlock(
              value: plant.pruning,
              description: pruningDescription,
            ),
        ]),
      ),
      _buildDetailsSection(
        context,
        _buildRows([
          _PlantField('Souhait', plant.wish),
          if (plant.sourceUrl?.trim().isNotEmpty == true)
            _PlantLinkRow(label: 'Source', url: plant.sourceUrl!.trim()),
        ]),
      ),
    ];

    return SafeArea(
      top: showTitleHeader,
      bottom: true,
      child: CustomScrollView(
        slivers: [
          if (showTitleHeader) _buildTitleHeader(context, plant.name),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (imageUrl != null) PlantThumbnail(imageUrl: imageUrl),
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
                if (zonesSection != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: zonesSection!,
                  ),
                if (metrics.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < metrics.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(child: _MetricCard(metric: metrics[i])),
                          ],
                        ],
                      ),
                    ),
                  ),
                if (timelineMonths.isNotEmpty && timelineLabel != null) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: PlantPeriodTimeline(
                      label: 'Période de floraison',
                      period: timelineLabel,
                      months: timelineMonths,
                      headerKey: const ValueKey('flowering-period-header'),
                      monthKeyPrefix: 'flowering',
                      activeLabel: 'floraison',
                      inactiveLabel: 'hors floraison',
                    ),
                  ),
                ],
                if (pruningMonths.isNotEmpty && pruningPeriod != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: PlantPeriodTimeline(
                      label: 'Période de taille',
                      period: pruningPeriod,
                      months: pruningMonths,
                      monthKeyPrefix: 'pruning',
                      activeLabel: 'taille',
                      inactiveLabel: 'hors taille',
                    ),
                  ),
                for (final section in sections)
                  if (section != null) section,
                if (showTitleHeader &&
                    plant.sourceUrl?.trim().isNotEmpty == true)
                  _DeletePlantButton(plant: plant),
              ]),
            ),
          ),
        ],
      ),
    );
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
              kToolbarHeight -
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
      delegate: _PlantTitleHeaderDelegate(
        title: title,
        onBack: () => Navigator.of(context).pop(),
        backgroundColor: colors.surface,
        expandedStyle: effectiveExpandedStyle,
        collapsedStyle: effectiveCollapsedStyle,
        expandedHeight: expandedHeight,
        titleLineHeight: lineHeight,
        titleLineCount: lineCount,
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

  List<Widget> _buildRows(List<Object> fields) {
    final rows = <Widget>[];
    for (final field in fields) {
      if (field is _PlantField) {
        final value = _clean(field.value);
        if (value != null) {
          rows.add(_PlantInfoRow(label: field.label, value: value));
        }
      } else if (field is Widget) {
        rows.add(field);
      }
    }
    return rows;
  }

  /// Section « Détails » refermable : même carte que les autres sections,
  /// mais le contenu est masqué par défaut.
  Widget? _buildDetailsSection(BuildContext context, List<Widget> rows) {
    if (rows.isEmpty) return null;

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final children = <Widget>[];
    for (var i = 0; i < rows.length; i++) {
      if (i > 0) {
        children.add(
          Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: colors.outlineVariant,
          ),
        );
      }
      children.add(rows[i]);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: colors.surfaceContainerLowest,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          childrenPadding: EdgeInsets.zero,
          // Sans bordure : Material 3 ajoute sinon des lignes grises
          // en haut et en bas de la tuile quand elle se déplie.
          shape: const Border(),
          collapsedShape: const Border(),
          title: Text('Détails', style: theme.textTheme.titleMedium),
          iconColor: colors.primary,
          collapsedIconColor: colors.primary,
          children: children,
        ),
      ),
    );
  }
}

class _DeletePlantButton extends StatelessWidget {
  const _DeletePlantButton({required this.plant});

  final Plant plant;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          key: const ValueKey('delete-plant-button'),
          onPressed: () => _confirmAndDeletePlant(context, plant),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Supprimer cette plante'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            side: BorderSide(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ),
    );
  }
}

Future<void> _confirmAndDeletePlant(BuildContext context, Plant plant) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Supprimer cette plante ?'),
      content: Text('« ${plant.name} » sera retirée de votre liste.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          key: const ValueKey('confirm-delete-plant'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Supprimer'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  final sourceUrl = plant.sourceUrl!.trim();
  try {
    final deleted = await DatabaseHelper().deletePlantBySourceUrl(sourceUrl);
    if (!deleted) {
      throw StateError('La plante "${plant.name}" est introuvable en base.');
    }
    if (!context.mounted) return;

    context.read<AppModel>().removePlantBySourceUrl(sourceUrl);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('« ${plant.name} » a été supprimée.')),
    );
  } catch (error, stackTrace) {
    developer.log(
      'Erreur lors de la suppression de la plante "${plant.name}".',
      error: error,
      stackTrace: stackTrace,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Impossible de supprimer cette plante.')),
    );
  }
}

class _PlantTitleHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _PlantTitleHeaderDelegate({
    required this.title,
    required this.onBack,
    required this.backgroundColor,
    required this.expandedStyle,
    required this.collapsedStyle,
    required this.expandedHeight,
    required this.titleLineHeight,
    required this.titleLineCount,
  });

  final String title;
  final VoidCallback onBack;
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
      key: const ValueKey('plant-title-header'),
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
                  key: const ValueKey('plant-page-title'),
                  maxLines: visibleLineCount,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _PlantTitleHeaderDelegate oldDelegate) {
    return oldDelegate.title != title ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.expandedStyle != expandedStyle ||
        oldDelegate.collapsedStyle != collapsedStyle ||
        oldDelegate.expandedHeight != expandedHeight ||
        oldDelegate.titleLineHeight != titleLineHeight ||
        oldDelegate.titleLineCount != titleLineCount;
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
      key: ValueKey('plant-metric-${metric.label}'),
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
  const _PlantInfoRow({
    required this.label,
    required this.value,
    this.valueStyle,
  });

  final String label;
  final String value;
  final TextStyle? valueStyle;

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
              style: valueStyle ?? theme.textTheme.bodyMedium,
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

/// Ligne avec le libellé en haut et le lien cliquable dessous, sur toute
/// la largeur (les URL longues ne tiennent pas sur une colonne de droite).
class _PlantLinkRow extends StatelessWidget {
  const _PlantLinkRow({required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          InkWell(
            onTap: () => _openUrl(context, url),
            child: Text(
              url,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _openUrl(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme) return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (error, stackTrace) {
    developer.log(
      'Impossible d’ouvrir le lien "$url".',
      error: error,
      stackTrace: stackTrace,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Impossible d’ouvrir le lien.')),
    );
  }
}

class _PlantField {
  const _PlantField(this.label, this.value);

  final String label;
  final String? value;
}

/// Bloc groupé « Conseils de taille » : libellé, valeur courte puis
/// descriptif long, sans séparateur entre eux.
class _PlantAdviceBlock extends StatelessWidget {
  const _PlantAdviceBlock({required this.value, required this.description});

  final String? value;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final shortValue = value;
    final longDescription = description;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Conseils de taille',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          if (shortValue != null) ...[
            const SizedBox(height: 4),
            Text(
              shortValue,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (longDescription != null) ...[
            const SizedBox(height: 6),
            Text(longDescription, style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

String? _clean(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
