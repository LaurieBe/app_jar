import 'package:app_jar/plant_scraper_settings.dart';
import 'package:app_jar/weather_settings.dart';
import 'package:flutter/material.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final _baseUrlController = TextEditingController();
  final _postalCodeController = TextEditingController();
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isSavingPostalCode = false;
  String? _loadError;
  String? _saveError;
  String? _postalCodeSaveError;

  @override
  void initState() {
    super.initState();
    _loadBaseUrl();
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  Future<void> _loadBaseUrl() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final baseUrl = await PlantScraperSettings.loadBaseUrl();
      final postalCode = await WeatherSettings.loadPostalCode();
      if (!mounted) return;
      _baseUrlController.text = baseUrl;
      _postalCodeController.text = postalCode ?? '';
      setState(() {
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Impossible de charger les paramètres : $error';
      });
    }
  }

  Future<void> _savePostalCode() async {
    if (_isSavingPostalCode) return;

    setState(() {
      _isSavingPostalCode = true;
      _postalCodeSaveError = null;
    });

    try {
      await WeatherSettings.savePostalCode(_postalCodeController.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Code postal enregistré.')),
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _postalCodeSaveError = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _postalCodeSaveError =
            'Impossible d’enregistrer le code postal : $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSavingPostalCode = false;
        });
      }
    }
  }

  Future<void> _saveBaseUrl() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    try {
      await PlantScraperSettings.saveBaseUrl(_baseUrlController.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Adresse de l’API enregistrée.')),
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _saveError = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saveError = 'Impossible d’enregistrer le paramètre : $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Administration')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _buildContent(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_loadError!),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _loadBaseUrl,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      );
    }

    return ListView(
      shrinkWrap: true,
      children: [
        Text(
          'Configuration de l’API',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(
          'Cette adresse est enregistrée sur cet appareil et utilisée pour '
          'les recherches de plantes en ligne.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _baseUrlController,
          keyboardType: TextInputType.url,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(
            labelText: 'PLANT_SCRAPER_BASE_URL',
            hintText: 'http://192.168.1.20:8765',
            border: OutlineInputBorder(),
          ),
        ),
        if (_saveError != null) ...[
          const SizedBox(height: 12),
          Text(
            _saveError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _isSaving ? null : _saveBaseUrl,
          icon: _isSaving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
          label: const Text('Enregistrer'),
        ),
        const SizedBox(height: 32),
        Text('Alerte météo', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          'Le code postal sert à rechercher les prévisions locales pour toutes '
          'les plantes de votre collection.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _postalCodeController,
          keyboardType: TextInputType.number,
          maxLength: 5,
          decoration: const InputDecoration(
            labelText: 'Code postal (France)',
            hintText: '75001',
            border: OutlineInputBorder(),
          ),
        ),
        if (_postalCodeSaveError != null) ...[
          const SizedBox(height: 12),
          Text(
            _postalCodeSaveError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _isSavingPostalCode ? null : _savePostalCode,
          icon: _isSavingPostalCode
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
          label: const Text('Enregistrer le code postal'),
        ),
      ],
    );
  }
}
