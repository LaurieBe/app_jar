import 'package:app_jar/frost_palette.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plantpage.dart';
import 'package:app_jar/weather_formatting.dart';
import 'package:app_jar/weather_icons.dart';
import 'package:app_jar/weather_service.dart';
import 'package:app_jar/weather_settings.dart';
import 'package:app_jar/widgets/plant_row_thumbnail.dart';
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
  final _alertsSectionKey = GlobalKey();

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
    final textTheme = theme.textTheme;
    final visibleDays = _forecast.days.take(4).toList();
    final plantAlerts = _plantAlerts(visibleDays);
    final firstRiskDay = _firstRiskDay(visibleDays);
    final firstHighRiskDay = _firstRiskDay(visibleDays, highRiskOnly: true);
    final worstRiskLevel = FrostPalette.worstLevel(
      plantAlerts.map((alert) => alert.risk.level),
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
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  _RiskSummaryCard(
                    firstRiskDay: firstRiskDay,
                    firstHighRiskDay: firstHighRiskDay,
                    worstLevel: worstRiskLevel,
                    sensitivePlantCount: plantAlerts.length,
                    allPlantsWithoutHardiness: _allPlantsWithoutHardiness,
                  ),
                  if (_refreshError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colors.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 18,
                            color: colors.onErrorContainer,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _refreshError!,
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.onErrorContainer,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _isRefreshing ? null : _refresh,
                            child: const Text('Réessayer'),
                          ),
                        ],
                      ),
                    ),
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
                              child: _ForecastDayCard(
                                day: visibleDays[index],
                                onTap: visibleDays[index].plantRisks.isEmpty
                                    ? null
                                    : _scrollToAlerts,
                              ),
                            ),
                          ),
                      ],
                    ),

                  const SizedBox(height: 24),
                  Container(
                    key: _alertsSectionKey,
                    child: Text(
                      'Vos plantes sensibles',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (plantAlerts.isEmpty)
                    Text(
                      _allPlantsWithoutHardiness
                          ? 'Aucun seuil de rusticité renseigné pour évaluer vos plantes.'
                          : 'Aucune plante à protéger contre le froid sur ces 4 jours.',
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
                      '${_forecast.plantsWithoutHardinessCount} '
                      'plante${_forecast.plantsWithoutHardinessCount > 1 ? 's' : ''} '
                      'sans seuil de rusticité ne peuvent pas être évaluées.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    'Prévisions Open-Meteo · ${_forecast.locationName} '
                    '(${_forecast.postalCode})',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _scrollToAlerts() {
    final sectionContext = _alertsSectionKey.currentContext;
    if (sectionContext == null) return;
    Scrollable.ensureVisible(
      sectionContext,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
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
  const _ForecastDayCard({required this.day, required this.onTap});

  final WeatherRiskDay day;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;
    final worstLevel = FrostPalette.worstLevel(
      day.plantRisks.map((risk) => risk.level),
    );
    final palette = worstLevel == null
        ? FrostPalette(
            background: colors.surfaceContainerLowest,
            content: colors.onSurfaceVariant,
          )
        : FrostPalette.forLevel(colors, worstLevel);
    final icon = weatherIconForConditions(
      minimumTemperatureCelsius: day.minimumTemperatureCelsius,
      weatherCode: day.weatherCode,
    );
    final riskCount = day.plantRisks.length;

    return Material(
      color: palette.background,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 126,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 10,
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
                      Icon(icon, size: 22, color: palette.content),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatWeatherTemperature(
                            day.minimumTemperatureCelsius,
                          ),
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
                ),
              ),
              if (riskCount > 0)
                Positioned(
                  top: 5,
                  right: 5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: palette.content,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$riskCount',
                      style: textTheme.labelSmall?.copyWith(
                        color: palette.background,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RiskSummaryCard extends StatelessWidget {
  const _RiskSummaryCard({
    required this.firstRiskDay,
    required this.firstHighRiskDay,
    required this.worstLevel,
    required this.sensitivePlantCount,
    required this.allPlantsWithoutHardiness,
  });

  final WeatherRiskDay? firstRiskDay;
  final WeatherRiskDay? firstHighRiskDay;
  final PlantWeatherRiskLevel? worstLevel;
  final int sensitivePlantCount;
  final bool allPlantsWithoutHardiness;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;
    final alertDay = firstHighRiskDay ?? firstRiskDay;
    final style = alertDay == null || worstLevel == null
        ? FrostPalette(
            background: colors.primaryContainer,
            content: colors.onPrimaryContainer,
          )
        : FrostPalette.forLevel(colors, worstLevel!);
    final headline = alertDay == null || worstLevel == null
        ? allPlantsWithoutHardiness
              ? 'SEUILS DE RUSTICITÉ À COMPLÉTER'
              : 'MÉTÉO DES PLANTES'
        : switch (worstLevel!) {
            PlantWeatherRiskLevel.extreme =>
              'FROID EXTRÊME · ${formatWeatherDay(alertDay.date).toUpperCase()}',
            PlantWeatherRiskLevel.high =>
              'RISQUE DE FROID · ${formatWeatherDay(alertDay.date).toUpperCase()}',
            PlantWeatherRiskLevel.moderate =>
              'VIGILANCE AU FROID · ${formatWeatherDay(alertDay.date).toUpperCase()}',
          };
    final message = alertDay == null || worstLevel == null
        ? allPlantsWithoutHardiness
              ? 'Les prévisions ne permettent pas encore d’évaluer le risque.'
              : 'Aucun risque sous les seuils de rusticité prévu dans les 4 prochains jours.'
        : 'La minimale descend jusqu’à '
              '${formatWeatherTemperature(alertDay.minimumTemperatureCelsius)} '
              '${formatWeatherDay(alertDay.date).toLowerCase()}.';
    final callToAction = worstLevel == PlantWeatherRiskLevel.moderate
        ? 'Voir les précautions'
        : 'À mettre à l’abri';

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
              '$sensitivePlantCount '
              'plante${sensitivePlantCount > 1 ? 's' : ''} '
              'sensible${sensitivePlantCount > 1 ? 's' : ''} · '
              '$callToAction',
              style: textTheme.labelSmall?.copyWith(color: style.content),
            ),
          ],
        ],
      ),
    );
  }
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
    final level = risk.level;
    final imageUrl = risk.imageUrl;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accentColor = switch (level) {
      PlantWeatherRiskLevel.extreme => FrostPalette.extremeContent,
      PlantWeatherRiskLevel.high => colors.error,
      PlantWeatherRiskLevel.moderate => colors.tertiary,
    };
    final levelIcon = switch (level) {
      PlantWeatherRiskLevel.extreme => Icons.ac_unit,
      PlantWeatherRiskLevel.high => Icons.home_outlined,
      PlantWeatherRiskLevel.moderate => Icons.visibility,
    };
    final isProtective =
        level == PlantWeatherRiskLevel.extreme ||
        level == PlantWeatherRiskLevel.high;

    return Card(
      color: colors.surfaceContainerLowest,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              PlantRowThumbnail(imageUrl: imageUrl),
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
                        Icon(levelIcon, size: 14, color: accentColor),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            isProtective
                                ? 'À mettre à l’abri dès '
                                      '${formatWeatherDay(alert.date).toLowerCase()}'
                                : 'À surveiller dès '
                                      '${formatWeatherDay(alert.date).toLowerCase()}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: accentColor,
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
