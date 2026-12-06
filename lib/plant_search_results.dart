import 'package:app_jar/database_helper.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_scraper_api.dart';
import 'package:app_jar/plantpage.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart' show DatabaseException;

class OnlinePlantSearchResults extends StatefulWidget {
  const OnlinePlantSearchResults({
    required this.candidates,
    required this.searchId,
    required this.scraperApi,
    this.embedded = false,
    this.onPlantSaved,
    super.key,
  });

  final List<PlantScraperCandidate> candidates;
  final String searchId;
  final PlantScraperApi scraperApi;
  final bool embedded;
  final ValueChanged<Plant>? onPlantSaved;

  @override
  State<OnlinePlantSearchResults> createState() =>
      _OnlinePlantSearchResultsState();
}

class _OnlinePlantSearchResultsState extends State<OnlinePlantSearchResults> {
  final Set<int> _selectedIds = {};
  final Set<int> _savedIds = {};
  final Map<int, Plant> _plantCache = {};
  final Map<int, String> _errors = {};
  bool _isSavingSelected = false;
  int _completedCount = 0;
  int _selectedCount = 0;
  String? _currentPlantName;

  Future<Plant> _loadPlant(PlantScraperCandidate candidate) async {
    final cachedPlant = _plantCache[candidate.id];
    if (cachedPlant != null) return cachedPlant;

    final plant = await widget.scraperApi.loadPlantDetails(
      widget.searchId,
      candidate.id,
    );
    if (mounted) {
      setState(() {
        _plantCache[candidate.id] = plant;
      });
    }
    return plant;
  }

  Future<void> _openPreview(PlantScraperCandidate candidate) async {
    if (_isSavingSelected) return;
    final result = await Navigator.of(context).push<_PlantSaveResult>(
      MaterialPageRoute(
        builder: (context) => _PlantPreviewPage(
          candidate: candidate,
          loadPlant: () => _loadPlant(candidate),
          initiallySaved: _savedIds.contains(candidate.id),
        ),
      ),
    );
    if (!mounted || result == null) return;

    setState(() {
      _savedIds.add(candidate.id);
      _selectedIds.remove(candidate.id);
      _errors.remove(candidate.id);
    });
    if (result.wasInserted) widget.onPlantSaved?.call(result.plant);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.wasInserted
              ? '${result.plant.name} ajoutée à la collection.'
              : '${result.plant.name} est déjà dans la collection.',
        ),
      ),
    );
  }

  Future<void> _saveSelected() async {
    if (_isSavingSelected) return;
    final selected =
        _selectedIds.where((id) => !_savedIds.contains(id)).toList()..sort();
    if (selected.isEmpty) return;

    setState(() {
      for (final id in selected) {
        _errors.remove(id);
      }
      _isSavingSelected = true;
      _completedCount = 0;
      _selectedCount = selected.length;
    });

    for (final id in selected) {
      final candidate = widget.candidates.firstWhere(
        (candidate) => candidate.id == id,
      );
      if (!mounted) return;
      setState(() {
        _currentPlantName = candidate.name;
      });

      try {
        final plant = await _loadPlant(candidate);
        final wasInserted = await DatabaseHelper().savePlant(plant);
        if (!mounted) return;
        setState(() {
          _savedIds.add(candidate.id);
          _selectedIds.remove(candidate.id);
          _errors.remove(candidate.id);
          _completedCount++;
        });
        if (wasInserted) widget.onPlantSaved?.call(plant);
      } on PlantScraperApiException catch (error) {
        _recordError(candidate, error.message);
      } on FormatException catch (error) {
        _recordError(candidate, error.message);
      } on DatabaseException catch (error) {
        _recordError(candidate, error.toString());
      } on ArgumentError catch (error) {
        _recordError(candidate, error.message?.toString() ?? error.toString());
      }
    }

    if (!mounted) return;
    final errorCount = selected.where(_errors.containsKey).length;
    setState(() {
      _isSavingSelected = false;
      _currentPlantName = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          errorCount == 0
              ? 'Les ${selected.length} plante(s) sélectionnées ont été traitées.'
              : 'Traitement terminé avec $errorCount erreur(s). Consultez les '
                    'résultats concernés pour réessayer.',
        ),
      ),
    );
  }

  void _recordError(PlantScraperCandidate candidate, String message) {
    if (!mounted) return;
    setState(() {
      _errors[candidate.id] = message;
      _completedCount++;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.candidates.isEmpty) {
      const emptyState = Center(child: Text('Aucun résultat trouvé.'));
      return widget.embedded
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: emptyState,
            )
          : const Scaffold(body: emptyState);
    }

    if (widget.embedded) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildCandidateList(shrinkWrap: true),
          if (_selectedIds.isNotEmpty) _buildSaveSelectedButton(),
        ],
      );
    }

    return Scaffold(
      body: _buildCandidateList(shrinkWrap: false),
      bottomNavigationBar: _selectedIds.isEmpty
          ? null
          : _buildSaveSelectedButton(),
    );
  }

  Widget _buildCandidateList({required bool shrinkWrap}) {
    return ListView.separated(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      itemCount: widget.candidates.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final candidate = widget.candidates[index];
        final isSaved = _savedIds.contains(candidate.id);
        final error = _errors[candidate.id];
        return ListTile(
          leading: Checkbox(
            value: _selectedIds.contains(candidate.id),
            onChanged: isSaved || _isSavingSelected
                ? null
                : (selected) {
                    setState(() {
                      if (selected ?? false) {
                        _selectedIds.add(candidate.id);
                      } else {
                        _selectedIds.remove(candidate.id);
                      }
                    });
                  },
          ),
          title: Text(candidate.name),
          subtitle: error == null
              ? null
              : Text(
                  'Échec : $error',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
          trailing: isSaved
              ? const Icon(Icons.bookmark_added)
              : IconButton(
                  tooltip: 'Aperçu de ${candidate.name}',
                  onPressed: _isSavingSelected
                      ? null
                      : () => _openPreview(candidate),
                  icon: const Icon(Icons.open_in_new),
                ),
          onTap: _isSavingSelected ? null : () => _openPreview(candidate),
        );
      },
    );
  }

  Widget _buildSaveSelectedButton() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isSavingSelected) ...[
              LinearProgressIndicator(
                value: _selectedCount == 0
                    ? null
                    : _completedCount / _selectedCount,
              ),
              const SizedBox(height: 8),
              Text(
                'Chargement : ${_currentPlantName ?? ''} '
                '(${_completedCount + 1}/$_selectedCount)',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
            ],
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isSavingSelected ? null : _saveSelected,
                icon: _isSavingSelected
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download_for_offline_outlined),
                label: Text(
                  'Charger et ajouter ${_selectedIds.length} plante(s)',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlantPreviewPage extends StatefulWidget {
  const _PlantPreviewPage({
    required this.candidate,
    required this.loadPlant,
    required this.initiallySaved,
  });

  final PlantScraperCandidate candidate;
  final Future<Plant> Function() loadPlant;
  final bool initiallySaved;

  @override
  State<_PlantPreviewPage> createState() => _PlantPreviewPageState();
}

class _PlantPreviewPageState extends State<_PlantPreviewPage> {
  Plant? _plant;
  String? _error;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final plant = await widget.loadPlant();
      if (!mounted) return;
      setState(() {
        _plant = plant;
        _isLoading = false;
      });
    } on PlantScraperApiException catch (error) {
      _setLoadError(error.message);
    } on FormatException catch (error) {
      _setLoadError(error.message);
    }
  }

  void _setLoadError(String message) {
    if (!mounted) return;
    setState(() {
      _error = message;
      _isLoading = false;
    });
  }

  Future<void> _save() async {
    final plant = _plant;
    if (plant == null || _isSaving || widget.initiallySaved) return;
    setState(() {
      _isSaving = true;
    });

    try {
      final wasInserted = await DatabaseHelper().savePlant(plant);
      if (!mounted) return;
      Navigator.of(context).pop(_PlantSaveResult(plant, wasInserted));
    } on DatabaseException catch (error) {
      _showSaveError(error.toString());
    } on ArgumentError catch (error) {
      _showSaveError(error.message?.toString() ?? error.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showSaveError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Impossible d’ajouter la plante : $message')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plant = _plant;
    return Scaffold(
      appBar: AppBar(title: Text(widget.candidate.name)),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Impossible de charger cette fiche : $_error',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            )
          : MyPlantCaracteristics(plantList: [plant!], index: 0),
      bottomNavigationBar: plant == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _isSaving || widget.initiallySaved
                        ? null
                        : _save,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            widget.initiallySaved
                                ? Icons.bookmark_added
                                : Icons.bookmark_add_outlined,
                          ),
                    label: Text(
                      widget.initiallySaved
                          ? 'Déjà dans ma collection'
                          : 'Ajouter à ma collection',
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _PlantSaveResult {
  const _PlantSaveResult(this.plant, this.wasInserted);

  final Plant plant;
  final bool wasInserted;
}
