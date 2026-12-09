import 'dart:developer';
import 'dart:io';

import 'package:app_jar/app_theme.dart';
import 'package:app_jar/database_helper.dart';
import 'package:app_jar/homepage.dart';
import 'package:app_jar/model.dart';
import 'package:app_jar/notification_service.dart';
import 'package:app_jar/weather_alert_background.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:workmanager/workmanager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initializeFrostAlerts();
  runApp(
    ChangeNotifierProvider(
      create: (context) => AppModel(),
      builder: (context, child) {
        return MaterialApp(
          theme: AppTheme.light,
          title: "Lil'garden",
          home: const _StartupScreen(),
        );
      },
    ),
  );
}

/// Met en place la notification d'alerte au froid : tâche quotidienne en
/// arrière-plan et permission de notification. Une erreur ne bloque pas
/// le démarrage de l'application.
Future<void> _initializeFrostAlerts() async {
  if (kIsWeb || !Platform.isAndroid) return;

  try {
    await FrostNotificationService.ensureInitialized();
    await FrostNotificationService.requestPermissionIfNeeded();
    await Workmanager().initialize(callbackDispatcher);
    await registerFrostAlertTask();
  } catch (error, stackTrace) {
    log(
      'Impossible d’activer la notification d’alerte au froid.',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

class _StartupScreen extends StatefulWidget {
  const _StartupScreen();

  @override
  State<_StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<_StartupScreen> {
  bool _isReady = false;
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final minimumSplashDuration = Future<void>.delayed(
      const Duration(milliseconds: 1500),
    );

    try {
      final plants = await DatabaseHelper().loadPlantsFromDB();
      await minimumSplashDuration;

      if (!mounted) return;
      context.read<AppModel>().replacePlants(plants);
      setState(() {
        _isLoading = false;
        _isReady = true;
      });
    } catch (error, stackTrace) {
      await minimumSplashDuration;

      if (!mounted) return;
      log(
        'Erreur lors de l’initialisation de la base de plantes.',
        error: error,
        stackTrace: stackTrace,
      );
      setState(() {
        _loadError = 'Impossible de charger les plantes.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isReady) return const HomePage();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/gardening.gif',
              width: 200,
              height: 200,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 16),
            Text(
              "Lil'garden",
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              _loadError ?? 'Préparation de votre jardin...',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (_isLoading) ...[
              const SizedBox(height: 16),
              const CircularProgressIndicator(),
            ],
            if (_loadError != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  setState(() {
                    _loadError = null;
                    _isLoading = true;
                  });
                  _initialize();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
