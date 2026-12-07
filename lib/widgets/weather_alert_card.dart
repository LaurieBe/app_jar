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
    return Card(
      color: _forecast == null
          ? colors.surfaceContainerLowest
          : const Color(0xFFFFF0E3),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('weather-alert-card'),
        onTap: _forecast == null ? null : _openDetails,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _buildContent(context),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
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

    final forecast = _forecast!;
    final riskPlants = _sensitivePlants(forecast);
    final firstRiskDay = _firstRiskDay(forecast);
    final hasHighRisk = riskPlants.any(
      (risk) => risk.level == PlantWeatherRiskLevel.high,
    );
    final allPlantsWithoutHardiness =
        widget.plants.isNotEmpty &&
        forecast.plantsWithoutHardinessCount == widget.plants.length;
    final title = firstRiskDay == null
        ? allPlantsWithoutHardiness
              ? 'Rusticité à compléter'
              : 'Pas de gel annoncé'
        : hasHighRisk
        ? 'Un coup de froid arrive'
        : 'Froid à surveiller';
    final subtitle = firstRiskDay == null
        ? allPlantsWithoutHardiness
              ? 'Les plantes ne peuvent pas encore être évaluées'
              : 'Aucun risque pour les 4 prochains jours'
        : 'Dès ${formatWeatherDay(firstRiskDay.date).toLowerCase()} · '
              '${formatWeatherTemperature(firstRiskDay.minimumTemperatureCelsius)}';
    final details = riskPlants.isEmpty
        ? 'Voir les prévisions'
        : '${riskPlants.length} plante(s) sensible(s) · Voir l’alerte';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.ac_unit,
          color: firstRiskDay == null
              ? Theme.of(context).colorScheme.primary
              : const Color(0xFF9E3F00),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: firstRiskDay == null
                      ? Theme.of(context).colorScheme.onSurface
                      : const Color(0xFF8F3900),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      details,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: Theme.of(context).colorScheme.primary,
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
        if (existing == null ||
            (risk.level == PlantWeatherRiskLevel.high &&
                existing.level == PlantWeatherRiskLevel.moderate)) {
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
