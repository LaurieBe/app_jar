import 'package:app_jar/app_theme.dart';
import 'package:app_jar/database_helper.dart';
import 'package:app_jar/homepage.dart';
import 'package:app_jar/model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(ChangeNotifierProvider(
      create: (context) => AppModel(),
      builder: (context, child) {
        return MaterialApp(
          theme: AppTheme.light,
          title: "Lil'garden",
          home: const _StartupScreen(),
        );
      }));
}

class _StartupScreen extends StatefulWidget {
  const _StartupScreen();

  @override
  State<_StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<_StartupScreen> {
  bool _isReady = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final minimumSplashDuration = Future<void>.delayed(
      const Duration(milliseconds: 1500),
    );
    final plants = await DatabaseHelper().loadPlantsFromDB();
    await minimumSplashDuration;

    if (!mounted) return;
    context.read<AppModel>().plantList = plants;
    setState(() {
      _isReady = true;
    });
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
              'Préparation de votre jardin...',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
