import 'package:app_jar/frost_palette.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/weather_alert_page.dart';
import 'package:app_jar/weather_formatting.dart';
import 'package:app_jar/weather_service.dart';
import 'package:app_jar/weather_settings.dart';
import 'package:flutter/material.dart';

class WeatherAlertCard extends StatefulWidget {
  const WeatherAlertCard({
    required this.plants,
    required this.onConfigureLocation,
    super.key,
    this.service = const WeatherService(),
  });

  final List<Plant> plants;
  final VoidCallback onConfigureLocation;
  final WeatherService service;

  @override
  State<WeatherAlertCard> createState() => _WeatherAlertCardState();
}

class _WeatherAlertCardState extends State<WeatherAlertCard> {
  bool _isLoading = true;
  bool _needsPostalCode = false;
  String? _errorMessage;
  WeatherForecast? _forecast;

  @override
  void initState() {
    super.initState();
    _loadForecast();
  }

  @override
  void didUpdateWidget(covariant WeatherAlertCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.plants, widget.plants) ||
        oldWidget.service != widget.service) {
      _loadForecast();
    }
  }

  Future<void> _loadForecast() async {
    setState(() {
      _isLoading = true;
      _needsPostalCode = false;
      _errorMessage = null;
      _forecast = null;
    });

    try {
      final postalCode = await WeatherSettings.loadPostalCode();
      if (postalCode == null || postalCode.trim().isEmpty) {
        if (!mounted) return;
        setState(() {
          _needsPostalCode = true;
          _isLoading = false;
        });
        return;
      }

      final forecast = await widget.service.loadForecast(
        postalCode,
        widget.plants,
      );
      if (!mounted) return;
      setState(() {
        _forecast = forecast;
        _isLoading = false;
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Prévisions indisponibles. Vérifiez votre connexion et réessayez.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openDetails() async {
    final forecast = _forecast;
    if (forecast == null) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WeatherAlertPage(
          plants: widget.plants,
          forecast: forecast,
          service: widget.service,
        ),
      ),
    );
    if (mounted) _loadForecast();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final content =
        _isLoading ||
            _needsPostalCode ||
            _errorMessage != null ||
            _forecast == null
        ? null
        : _resolveContent(_forecast!);
    return Card(
      color: content?.style.background ?? colors.surfaceContainerLowest,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('weather-alert-card'),
        onTap: content == null ? null : _openDetails,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _buildContent(context, content),
        ),
      ),
    );
  }

  /// Contenu de la carte : chaque situation apporte ses textes et sa
  /// palette (bleu sans alerte, puis la frost palette par niveau de risque).
  _WeatherCardContent _resolveContent(WeatherForecast forecast) {
    final colors = Theme.of(context).colorScheme;
    final calm = _WeatherCardStyle(
      background: colors.primaryFixed,
      content: colors.onPrimaryContainer,
    );

    final riskPlants = _sensitivePlants(forecast);
    final firstRiskDay = _firstRiskDay(forecast);
    final worstLevel = FrostPalette.worstLevel(
      riskPlants.map((risk) => risk.level),
    );
    final allPlantsWithoutHardiness =
        widget.plants.isNotEmpty &&
        forecast.plantsWithoutHardinessCount == widget.plants.length;

    if (firstRiskDay == null || worstLevel == null) {
      return _WeatherCardContent(
        style: calm,
        title: allPlantsWithoutHardiness
            ? 'Rusticité à compléter'
            : 'Pas de gel annoncé',
        subtitle: allPlantsWithoutHardiness
            ? 'Les plantes ne peuvent pas encore être évaluées'
            : 'Aucun risque pour les 4 prochains jours',
        details: 'Voir les prévisions',
      );
    }

    final palette = FrostPalette.forLevel(colors, worstLevel);
    final style = _WeatherCardStyle(
      background: palette.background,
      content: palette.content,
    );
    final count = riskPlants.length;
    final details =
        '$count plante${count > 1 ? 's' : ''} '
        'sensible${count > 1 ? 's' : ''} · Voir l’alerte';
    final title = switch (worstLevel) {
      PlantWeatherRiskLevel.extreme => 'Alerte froid extrême',
      PlantWeatherRiskLevel.high => 'Un coup de froid arrive',
      PlantWeatherRiskLevel.moderate => 'Froid à surveiller',
    };
    return _WeatherCardContent(
      style: style,
      title: title,
      subtitle:
          'Dès ${formatWeatherDay(firstRiskDay.date).toLowerCase()} · '
          '${formatWeatherTemperature(firstRiskDay.minimumTemperatureCelsius)}',
      details: details,
    );
  }

  Widget _buildContent(BuildContext context, _WeatherCardContent? content) {
    if (_isLoading) {
      return const Row(
        children: [
          SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 12),
          Expanded(child: Text('Chargement des prévisions météo...')),
        ],
      );
    }

    if (_needsPostalCode) {
      return _MessageContent(
        icon: Icons.location_on_outlined,
        message: 'Configurez votre code postal pour afficher les alertes.',
        actionLabel: 'Configurer',
        onAction: widget.onConfigureLocation,
      );
    }

    if (_errorMessage != null) {
      return _MessageContent(
        icon: Icons.cloud_off_outlined,
        message: _errorMessage!,
        actionLabel: 'Réessayer',
        onAction: _loadForecast,
      );
    }

    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final card = content!;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.ac_unit, color: card.style.content),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                card.title,
                style: textTheme.titleMedium?.copyWith(
                  color: card.style.content,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                card.subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: card.style.content.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      card.details,
                      style: textTheme.bodySmall?.copyWith(
                        color: card.style.content,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: card.style.content,
                    size: 20,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<PlantWeatherRisk> _sensitivePlants(WeatherForecast forecast) {
    final risksByName = <String, PlantWeatherRisk>{};
    for (final day in forecast.days.take(4)) {
      for (final risk in day.plantRisks) {
        final key = risk.sourceUrl ?? risk.plantName;
        final existing = risksByName[key];
        if (existing == null || risk.level.index > existing.level.index) {
          risksByName[key] = risk;
        }
      }
    }
    return risksByName.values.toList();
  }

  WeatherRiskDay? _firstRiskDay(WeatherForecast forecast) {
    for (final day in forecast.days.take(4)) {
      if (day.plantRisks.isNotEmpty) return day;
    }
    return null;
  }
}

class _WeatherCardStyle {
  const _WeatherCardStyle({required this.background, required this.content});

  final Color background;
  final Color content;
}

class _WeatherCardContent {
  const _WeatherCardContent({
    required this.style,
    required this.title,
    required this.subtitle,
    required this.details,
  });

  final _WeatherCardStyle style;
  final String title;
  final String subtitle;
  final String details;
}

class _MessageContent extends StatelessWidget {
  const _MessageContent({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, color: colors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Alerte météo',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(message, style: Theme.of(context).textTheme.bodySmall),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onAction,
                  child: Text(actionLabel),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
