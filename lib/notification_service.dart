import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Affiche les notifications système d'alerte au froid.
///
/// Sert à la fois depuis l'isolate principal (permission, initialisation)
/// et depuis l'isolate d'arrière-plan (affichage de l'alerte), chaque
/// isolate ayant sa propre instance du plugin.
class FrostNotificationService {
  FrostNotificationService._();

  static const _channelId = 'frost_alerts';
  static const _channelName = 'Alertes de froid';
  static const _channelDescription =
      'Prévient quand le froid menace les plantes du jardin.';
  static const _notificationId = 1;

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  /// Initialise le plugin. Peut être appelé plusieurs fois.
  ///
  /// Nécessaire dans chaque isolate (principal et arrière-plan) avant
  /// d'afficher une notification.
  static Future<void> ensureInitialized() async {
    if (_initialized) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('ic_frost_notification'),
    );
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  /// Demande la permission d'afficher des notifications (Android 13+).
  ///
  /// À appeler uniquement depuis l'isolate principal, quand l'application
  /// est au premier plan.
  static Future<void> requestPermissionIfNeeded() async {
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  /// Affiche la notification d'alerte au froid, en remplaçant la précédente.
  static Future<void> showFrostAlert({
    required String title,
    required String body,
  }) async {
    await ensureInitialized();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    await _plugin.show(
      id: _notificationId,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }
}
