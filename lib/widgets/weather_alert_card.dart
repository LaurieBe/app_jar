import 'package:app_jar/plant.dart';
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

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _buildContent(context, colors),
      ),
    );
  }

  Widget _buildContent(BuildContext context, ColorScheme colors) {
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
        title: 'Alerte météo',
        message: 'Ajoutez votre code postal dans Administration.',
        actionLabel: 'Configurer',
        onAction: widget.onConfigureLocation,
      );
    }

    if (_errorMessage != null) {
      return _MessageContent(
        icon: Icons.cloud_off_outlined,
        title: 'Alerte météo',
        message: _errorMessage!,
        actionLabel: 'Réessayer',
        onAction: _loadForecast,
      );
    }

    final forecast = _forecast!;
    final riskDays = forecast.days
        .where((day) => day.plantRisks.isNotEmpty)
        .toList();
    final hasHighRisk = riskDays.any(
      (day) => day.plantRisks.any(
        (risk) => risk.level == PlantWeatherRiskLevel.high,
      ),
    );
    final titleColor = hasHighRisk ? colors.error : colors.tertiary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: titleColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Attention',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: titleColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Actualiser les prévisions',
              onPressed: _loadForecast,
              icon: const Icon(Icons.refresh),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        Text(
          '${forecast.locationName} · Prévisions sur 7 jours · Open-Meteo',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        if (forecast.plantsWithoutHardinessCount == widget.plants.length &&
            widget.plants.isNotEmpty)
          const Text('Aucun seuil de rusticité renseigné pour vos plantes.')
        else if (riskDays.isEmpty)
          const Text(
            'Aucun risque de froid détecté pour les 7 prochains jours.',
          )
        else
          for (final day in riskDays) _buildRiskDay(context, day),
        if (forecast.plantsWithoutHardinessCount > 0 &&
            forecast.plantsWithoutHardinessCount < widget.plants.length) ...[
          const SizedBox(height: 8),
          Text(
            '${forecast.plantsWithoutHardinessCount} plante(s) sans seuil '
            'de rusticité ne peuvent pas être évaluées.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  Widget _buildRiskDay(BuildContext context, WeatherRiskDay day) {
    final highRiskCount = day.plantRisks
        .where((risk) => risk.level == PlantWeatherRiskLevel.high)
        .length;
    final moderateRiskCount = day.plantRisks.length - highRiskCount;
    final shownRisks = day.plantRisks.take(3);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_formatDate(day.date)} · ${_formatTemperature(day.minimumTemperatureCelsius)}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Text(
            [
              if (highRiskCount > 0) '$highRiskCount à protéger',
              if (moderateRiskCount > 0) '$moderateRiskCount en vigilance',
            ].join(' · '),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          for (final risk in shownRisks)
            Padding(
              padding: const EdgeInsets.only(left: 12, top: 2),
              child: Text(
                '• ${risk.plantName} (seuil ${_formatTemperature(risk.hardinessTemperatureCelsius)})',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          if (day.plantRisks.length > shownRisks.length)
            Padding(
              padding: const EdgeInsets.only(left: 12, top: 2),
              child: Text(
                'et ${day.plantRisks.length - shownRisks.length} autre(s)',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  static String _formatDate(DateTime date) {
    const weekdays = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];
    final weekday = weekdays[date.weekday - 1];
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$weekday $day/$month';
  }

  static String _formatTemperature(double temperature) {
    final formatted = temperature
        .toStringAsFixed(1)
        .replaceFirst(RegExp(r'\.0$'), '')
        .replaceAll('.', ',');
    return '$formatted °C';
  }
}

class _MessageContent extends StatelessWidget {
  const _MessageContent({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon),
            const SizedBox(width: 8),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 8),
        Text(message),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(onPressed: onAction, child: Text(actionLabel)),
        ),
      ],
    );
  }
}
