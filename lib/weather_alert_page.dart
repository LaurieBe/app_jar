import 'package:app_jar/plant.dart';
import 'package:app_jar/plantpage.dart';
import 'package:app_jar/weather_formatting.dart';
import 'package:app_jar/weather_icons.dart';
import 'package:app_jar/weather_service.dart';
import 'package:app_jar/weather_settings.dart';
import 'package:flutter/material.dart';

class WeatherAlertPage extends StatefulWidget {
  const WeatherAlertPage({
    required this.plants,
    required this.forecast,
    required this.service,
    super.key,
  });

  final List<Plant> plants;
  final WeatherForecast forecast;
  final WeatherService service;

  @override
  State<WeatherAlertPage> createState() => _WeatherAlertPageState();
}

class _WeatherAlertPageState extends State<WeatherAlertPage> {
  late WeatherForecast _forecast = widget.forecast;
  bool _isRefreshing = false;
  String? _refreshError;

  Future<void> _refresh() async {
    if (_isRefreshing) return;
    setState(() {
      _isRefreshing = true;
      _refreshError = null;
    });

    try {
      final postalCode = await WeatherSettings.loadPostalCode();
      if (postalCode == null || postalCode.trim().isEmpty) {
        throw const FormatException(
          'Ajoutez un code postal dans Administration pour actualiser.',
        );
      }
      final forecast = await widget.service.loadForecast(
        postalCode,
        widget.plants,
      );
      if (!mounted) return;
      setState(() {
        _forecast = forecast;
        _isRefreshing = false;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _refreshError = error.message;
        _isRefreshing = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _refreshError =
            'Prévisions indisponibles. Vérifiez votre connexion et réessayez.';
        _isRefreshing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final visibleDays = _forecast.days.take(4).toList();
    final plantAlerts = _plantAlerts(visibleDays);
    final firstRiskDay = _firstRiskDay(visibleDays);
    final firstHighRiskDay = _firstRiskDay(visibleDays, highRiskOnly: true);
    final severeRisk = plantAlerts.any(
      (alert) => alert.risk.level == PlantWeatherRiskLevel.high,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alerte météo'),
        actions: [
          IconButton(
            tooltip: 'Actualiser les prévisions',
            onPressed: _isRefreshing ? null : _refresh,
            icon: _isRefreshing
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                _buildRiskSummary(
                  context,
                  firstRiskDay,
                  firstHighRiskDay,
                  severeRisk,
                  plantAlerts.length,
                ),
                if (_refreshError != null) ...[
                  const SizedBox(height: 12),
                  Text(_refreshError!, style: TextStyle(color: colors.error)),
                ],
                const SizedBox(height: 24),
                Text(
                  'Les 4 prochains jours',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (visibleDays.isEmpty)
                  const Text('Aucune prévision disponible.')
                else
                  Row(
                    children: [
                      for (var index = 0; index < visibleDays.length; index++)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: index == visibleDays.length - 1 ? 0 : 6,
                            ),
                            child: _ForecastDayCard(day: visibleDays[index]),
                          ),
                        ),
                    ],
                  ),

                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Vos plantes sensibles',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    if (plantAlerts.isNotEmpty)
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: colors.primaryContainer,
                        foregroundColor: colors.primary,
                        child: Text('${plantAlerts.length}'),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  plantAlerts.isEmpty
                      ? _allPlantsWithoutHardiness
                            ? 'Aucun seuil de rusticité renseigné pour évaluer vos plantes.'
                            : 'Aucune plante à protéger contre le froid sur ces 4 jours.'
                      : 'Si elles sont dehors, mettez-les à l’abri avant le froid.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                for (final alert in plantAlerts) ...[
                  _PlantAlertCard(
                    alert: alert,
                    onTap: () => _openPlant(alert.risk),
                  ),
                  const SizedBox(height: 8),
                ],
                if (_forecast.plantsWithoutHardinessCount > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${_forecast.plantsWithoutHardinessCount} plante(s) sans '
                    'seuil de rusticité ne peuvent pas être évaluées.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Prévisions Open-Meteo · ${_forecast.locationName} '
                  '(${_forecast.postalCode})',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRiskSummary(
    BuildContext context,
    WeatherRiskDay? firstRiskDay,
    WeatherRiskDay? firstHighRiskDay,
    bool severeRisk,
    int sensitivePlantCount,
  ) {
    final alertDay = firstHighRiskDay ?? firstRiskDay;
    final allPlantsWithoutHardiness = _allPlantsWithoutHardiness;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;
    // Bleu sans alerte, orange dès qu'un risque est prévu.
    final style = alertDay == null
        ? _RiskSummaryStyle(colors.primaryContainer, colors.onPrimaryContainer)
        : _RiskSummaryStyle(colors.errorContainer, colors.onErrorContainer);
    final headline = alertDay == null
        ? allPlantsWithoutHardiness
              ? 'SEUILS DE RUSTICITÉ À COMPLÉTER'
              : 'MÉTÉO DES PLANTES'
        : severeRisk
        ? 'RISQUE DE FROID · ${formatWeatherDay(alertDay.date).toUpperCase()}'
        : 'VIGILANCE AU FROID · ${formatWeatherDay(alertDay.date).toUpperCase()}';
    final message = alertDay == null
        ? allPlantsWithoutHardiness
              ? 'Les prévisions ne permettent pas encore d’évaluer le risque.'
              : 'Aucun risque sous les seuils de rusticité prévu dans les 4 prochains jours.'
        : 'La minimale descend jusqu’à '
              '${formatWeatherTemperature(alertDay.minimumTemperatureCelsius)} '
              '${formatWeatherDay(alertDay.date).toLowerCase()}.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.ac_unit, color: style.content, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  headline,
                  style: textTheme.labelSmall?.copyWith(
                    color: style.content,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: textTheme.bodyMedium?.copyWith(color: style.content),
          ),
          if (sensitivePlantCount > 0) ...[
            const SizedBox(height: 8),
            Text(
              '$sensitivePlantCount plante(s) sensible(s) · '
              '${severeRisk ? 'À mettre à l’abri' : 'Voir les précautions'}',
              style: textTheme.labelSmall?.copyWith(color: style.content),
            ),
          ],
        ],
      ),
    );
  }

  List<_PlantAlert> _plantAlerts(List<WeatherRiskDay> days) {
    final alertsByName = <String, _PlantAlert>{};
    for (final day in days) {
      for (final risk in day.plantRisks) {
        final key = risk.sourceUrl ?? risk.plantName;
        final existing = alertsByName[key];
        if (existing == null ||
            (risk.level == PlantWeatherRiskLevel.high &&
                existing.risk.level == PlantWeatherRiskLevel.moderate)) {
          alertsByName[key] = _PlantAlert(risk, day.date);
        }
      }
    }

    final alerts = alertsByName.values.toList()
      ..sort((first, second) {
        final riskOrder = second.risk.level.index.compareTo(
          first.risk.level.index,
        );
        return riskOrder != 0
            ? riskOrder
            : first.risk.plantName.compareTo(second.risk.plantName);
      });
    return alerts;
  }

  WeatherRiskDay? _firstRiskDay(
    List<WeatherRiskDay> days, {
    bool highRiskOnly = false,
  }) {
    for (final day in days) {
      if (day.plantRisks.any(
        (risk) => !highRiskOnly || risk.level == PlantWeatherRiskLevel.high,
      )) {
        return day;
      }
    }
    return null;
  }

  bool get _allPlantsWithoutHardiness =>
      widget.plants.isNotEmpty &&
      _forecast.plantsWithoutHardinessCount == widget.plants.length;

  void _openPlant(PlantWeatherRisk risk) {
    final index = _plantIndex(risk);
    if (index == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MyPlantPage(plantList: widget.plants, index: index),
      ),
    );
  }

  int? _plantIndex(PlantWeatherRisk risk) {
    final sourceUrl = risk.sourceUrl;
    for (var index = 0; index < widget.plants.length; index++) {
      final plant = widget.plants[index];
      if (sourceUrl != null && sourceUrl.isNotEmpty) {
        if (plant.sourceUrl == sourceUrl) return index;
      } else if (plant.name == risk.plantName) {
        return index;
      }
    }
    return null;
  }
}

class _ForecastDayCard extends StatelessWidget {
  const _ForecastDayCard({required this.day});

  final WeatherRiskDay day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;
    final hasHighRisk = day.plantRisks.any(
      (risk) => risk.level == PlantWeatherRiskLevel.high,
    );
    final hasModerateRisk = day.plantRisks.isNotEmpty;
    final backgroundColor = hasHighRisk
        ? colors.errorContainer
        : hasModerateRisk
        ? colors.errorContainer.withValues(alpha: 0.3)
        : colors.surfaceContainerLowest;
    final icon = weatherIconForConditions(
      minimumTemperatureCelsius: day.minimumTemperatureCelsius,
      weatherCode: day.weatherCode,
    );

    return Container(
      height: 126,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatWeatherDay(day.date, abbreviated: true),
              style: textTheme.bodySmall,
            ),
          ),
          Icon(icon, size: 22, color: colors.onErrorContainer),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatWeatherTemperature(day.minimumTemperatureCelsius),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'max. ${formatWeatherTemperature(day.maximumTemperatureCelsius)}',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _RiskSummaryStyle {
  const _RiskSummaryStyle(this.background, this.content);

  final Color background;
  final Color content;
}

class _PlantAlert {
  const _PlantAlert(this.risk, this.date);

  final PlantWeatherRisk risk;
  final DateTime date;
}

class _PlantAlertCard extends StatelessWidget {
  const _PlantAlertCard({required this.alert, required this.onTap});

  final _PlantAlert alert;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final risk = alert.risk;
    final isHighRisk = risk.level == PlantWeatherRiskLevel.high;
    final imageUrl = risk.imageUrl;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      color: colors.surfaceContainerLowest,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 58,
                  height: 58,
                  child: imageUrl == null || imageUrl.isEmpty
                      ? ColoredBox(
                          color: colors.primaryContainer,
                          child: Icon(
                            Icons.eco_outlined,
                            color: colors.primary,
                          ),
                        )
                      : Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return ColoredBox(
                              color: colors.primaryContainer,
                              child: Icon(
                                Icons.eco_outlined,
                                color: colors.primary,
                              ),
                            );
                          },
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      risk.plantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Sensible sous '
                      '${formatWeatherTemperature(risk.hardinessTemperatureCelsius)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          isHighRisk ? Icons.home_outlined : Icons.visibility,
                          size: 14,
                          color: isHighRisk ? colors.primary : colors.tertiary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            isHighRisk
                                ? 'À mettre à l’abri dès '
                                      '${formatWeatherDay(alert.date).toLowerCase()}'
                                : 'À surveiller dès '
                                      '${formatWeatherDay(alert.date).toLowerCase()}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: isHighRisk
                                  ? colors.primary
                                  : colors.tertiary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
