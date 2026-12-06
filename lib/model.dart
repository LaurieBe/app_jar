import 'package:app_jar/plant.dart';
import 'package:flutter/foundation.dart';
// /!\ unsupported by web app

class AppModel extends ChangeNotifier {
  List<Plant> _plantList = const [];

  List<Plant> get plantList => _plantList;

  void replacePlants(Iterable<Plant> plants) {
    _plantList = List<Plant>.unmodifiable(plants);
    notifyListeners();
  }

  void addPlant(Plant plant) {
    if (_plantList.any((existing) => existing.sourceUrl == plant.sourceUrl)) {
      return;
    }

    _plantList = List<Plant>.unmodifiable([..._plantList, plant]);
    notifyListeners();
  }

  bool removePlantBySourceUrl(String sourceUrl) {
    final updatedPlants = _plantList
        .where((plant) => plant.sourceUrl != sourceUrl)
        .toList();
    if (updatedPlants.length == _plantList.length) return false;

    _plantList = List<Plant>.unmodifiable(updatedPlants);
    notifyListeners();
    return true;
  }
}
