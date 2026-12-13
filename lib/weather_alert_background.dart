import 'dart:developer';
import 'dart:ui' show DartPluginRegistrant;

import 'package:app_jar/database_helper.dart';
import 'package:app_jar/frost_palette.dart';
import 'package:app_jar/notification_service.dart';
import 'package:app_jar/weather_formatting.dart';
import 'package:app_jar/weather_service.dart';
import 'package:app_jar/weather_settings.dart';
import 'package:workmanager/workmanager.dart';

const frostAlertTaskName = 'frost_alert_daily';
const _frostAlertUniqueName = 'frost_alert_daily_unique';
const _visibleDaysCount = 4;

/// Enregistre la tâche quotidienne de vérification du froid.
///
/// Android exécute la tâche environ toutes les [frequency], quand l'appareil
/// a une connexion ; l'heure exacte n'est pas garantie.
Future<void> registerFrostAlertTask() async {
  await Workmanager().registerPeriodicTask(
    _frostAlertUniqueName,
    frostAlertTaskName,
    frequency: const Duration(hours: 12),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
  );
}

/// Point d'entrée des tâches d'arrière-plan, appelé par Android.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    if (taskName != frostAlertTaskName) return true;
    DartPluginRegistrant.ensureInitialized();
    try {
      await checkFrostRiskAndNotify();
      return true;
    } catch (error, stackTrace) {
      log(
        'Échec de la vérification du risque de froid en arrière-plan.',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  });
}

/// Recharge prévisions et plantes, puis notifie si une plante est menacée.
Future<void> checkFrostRiskAndNotify() async {
  final postalCode = await WeatherSettings.loadPostalCode();
  if (postalCode == null || postalCode.trim().isEmpty) return;

  final plants = await DatabaseHelper().loadPlantsFromDB();
  if (plants.isEmpty) return;

  final forecast = await const WeatherService().loadForecast(
    postalCode,
    plants,
  );
  final message = buildFrostAlertMessage(forecast);
  if (message == null) return;

  await FrostNotificationService.showFrostAlert(
    title: message.title,
    body: message.body,
  );
}

/// Titre et corps de la notification pour les [visiblesDaysCount] prochains
/// jours, ou null si aucune plante n'est menacée.
FrostAlertMessage? buildFrostAlertMessage(WeatherForecast forecast) {
  final days = forecast.days.take(_visibleDaysCount).toList();
  WeatherRiskDay? firstRiskDay;
  final levels = <PlantWeatherRiskLevel>[];
  final plantNames = <String>{};

  for (final day in days) {
    for (final risk in day.plantRisks) {
      plantNames.add(risk.plantName);
      levels.add(risk.level);
      firstRiskDay ??= day;
    }
  }
  final worstLevel = FrostPalette.worstLevel(levels);
  if (firstRiskDay == null || worstLevel == null || plantNames.isEmpty) {
    return null;
  }

  final count = plantNames.length;
  final title = switch (worstLevel) {
    PlantWeatherRiskLevel.extreme => 'Alerte froid extrême',
    PlantWeatherRiskLevel.high => 'Froid à prévoir : plantes à protéger',
    PlantWeatherRiskLevel.moderate => 'Vigilance au froid sur vos plantes',
  };
  final isProtective =
      worstLevel == PlantWeatherRiskLevel.high ||
      worstLevel == PlantWeatherRiskLevel.extreme;
  final body =
      'Minimale de '
      '${formatWeatherTemperature(firstRiskDay.minimumTemperatureCelsius)} '
      'prévue ${formatWeatherDay(firstRiskDay.date).toLowerCase()} pour '
      '$count plante${count > 1 ? 's' : ''} '
      'sensible${count > 1 ? 's' : ''}.'
      '${isProtective ? ' Mettez-les à l’abri avant ce jour.' : ''}';

  return FrostAlertMessage(title: title, body: body);
}

class FrostAlertMessage {
  const FrostAlertMessage({required this.title, required this.body});

  final String title;
  final String body;
}
