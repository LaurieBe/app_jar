import 'package:animations/animations.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plantpage.dart';
import 'package:app_jar/plant_scraper_api.dart';
import 'package:flutter/material.dart';
// /!\ unsupported by web app

class PlantListPage extends StatelessWidget {
  const PlantListPage({super.key, required this.plantList});
  final List<Plant> plantList;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Plantes'),
      ),
      body: MyPlantList(plantList: plantList),
    );
  }
}

class MyPlantList extends StatefulWidget {
  const MyPlantList({required this.plantList, super.key});
  final List<Plant> plantList;

  @override
  State<MyPlantList> createState() => _MyPlantListState();
}

class _MyPlantListState extends State<MyPlantList> {
  final TextEditingController _searchController = TextEditingController();
  final PlantScraperApi _scraperApi = PlantScraperApi();
  List<Plant> _scraperResults = [];
  bool _showingScraperResults = false;
  bool _isLoading = false;
  String? _searchError;

  @override
  void dispose() {
    _searchController.dispose();
    _scraperApi.close();
    super.dispose();
  }

  Future<void> _searchOnline(String query) async {
    final searchText = query.trim();
    if (_isLoading) return;
    if (searchText.isEmpty) {
      setState(() {
        _searchError =
            'Saisis un nom de plante pour lancer la recherche en ligne.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _searchError = null;
      _showingScraperResults = false;
    });

    try {
      final results = await _scraperApi.search(searchText);
      if (!mounted) return;
      setState(() {
        _scraperResults = results;
        _showingScraperResults = true;
      });
    } on PlantScraperApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _searchError = error.toString();
      });
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _searchError = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final plants = _showingScraperResults
        ? _scraperResults
        : widget.plantList.where((plant) {
            return plant.name.toLowerCase().contains(query) ||
                (plant.scientificName?.toLowerCase().contains(query) ?? false);
          }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (_) {
              setState(() {
                _showingScraperResults = false;
                _searchError = null;
              });
            },
            onSubmitted: _searchOnline,
            decoration: InputDecoration(
              labelText: 'Rechercher une plante',
              hintText: 'Nom commun ou scientifique',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip: 'Rechercher en ligne',
                onPressed: _isLoading
                    ? null
                    : () => _searchOnline(_searchController.text),
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.travel_explore),
              ),
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        if (_isLoading) const LinearProgressIndicator(),
        if (_searchError != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              _searchError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        Expanded(
          child: plants.isEmpty
              ? Center(
                  child: Text(
                    _showingScraperResults
                        ? 'Aucun résultat trouvé.'
                        : 'Aucune plante correspondante dans la liste locale.',
                  ),
                )
              : ListView.separated(
                  itemCount: plants.length,
                  itemBuilder: (context, index) {
                    final plant = plants[index];
                    final sizeAsText =
                        plant.size == null ? '' : '${plant.size} m';
                    return _OpenContainerWrapper(
                      plantList: plants,
                      index: index,
                      closedChild: ListTile(
                        title: Text(plant.name),
                        subtitle: Text(plant.scientificName ?? ''),
                        trailing: Text(sizeAsText),
                      ),
                    );
                  },
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                ),
        ),
      ],
    );
  }
}

class _OpenContainerWrapper extends StatelessWidget {
  const _OpenContainerWrapper(
      {required this.plantList,
      required this.index,
      required this.closedChild});
  final List<Plant> plantList;
  final int index;
  final Widget closedChild;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OpenContainer(
      openBuilder: (context, closedContainer) {
        return MyPlantPage(plantList: plantList, index: index);
      },
      openColor: theme.cardColor,
      closedShape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(0)),
      ),
      closedElevation: 0,
      closedColor: theme.cardColor,
      closedBuilder: (context, openContainer) {
        return InkWell(
          onTap: () {
            openContainer();
          },
          child: closedChild,
        );
      },
    );
  }
}
