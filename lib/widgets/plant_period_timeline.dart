import 'package:app_jar/plant_data.dart';
import 'package:flutter/material.dart';

/// Row of the 12 month bars, filled for the months in [months].
class PlantMonthBars extends StatelessWidget {
  const PlantMonthBars({
    required this.months,
    this.monthKeyPrefix = 'period',
    this.activeLabel = 'actif',
    this.inactiveLabel = 'inactif',
    super.key,
  });

  final Set<int> months;
  final String monthKeyPrefix;
  final String activeLabel;
  final String inactiveLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        for (var month = 1; month <= 12; month++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Semantics(
                label:
                    '${plantMonthShortNames[month - 1]}: '
                    '${months.contains(month) ? activeLabel : inactiveLabel}',
                child: Container(
                  key: ValueKey('$monthKeyPrefix-month-$month'),
                  height: 8,
                  decoration: BoxDecoration(
                    color: months.contains(month)
                        ? colors.primary
                        : colors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Card showing a period label, its free-text value and the month bars.
class PlantPeriodTimeline extends StatelessWidget {
  const PlantPeriodTimeline({
    required this.label,
    required this.period,
    required this.months,
    this.headerKey,
    this.monthKeyPrefix = 'period',
    this.activeLabel = 'actif',
    this.inactiveLabel = 'inactif',
    super.key,
  });

  final String label;
  final String period;
  final Set<int> months;
  final Key? headerKey;
  final String monthKeyPrefix;
  final String activeLabel;
  final String inactiveLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              key: headerKey,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: Text(
                    period,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            PlantMonthBars(
              months: months,
              monthKeyPrefix: monthKeyPrefix,
              activeLabel: activeLabel,
              inactiveLabel: inactiveLabel,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final month in plantMonthShortNames)
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        month,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
