import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:io';
import 'package:app_jar/plant.dart';
import 'dart:developer';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class DatabaseHelper {
  //Crée une instance unique de DatabaseHelper au démarrage, stockée dans _instance
  static final DatabaseHelper _instance = DatabaseHelper._internal();

  factory DatabaseHelper() {
    return _instance;
  }

  DatabaseHelper._internal();

  //Accès à la base de données, stockée dans _database
  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    // Chemin de la base de données
    final appDir = await getApplicationDocumentsDirectory();
    final dbDir = Directory(join(appDir.path, 'databases'));
    await dbDir.create(recursive: true);
    final path = join(dbDir.path, 'plantes.db');

    // Vérifier si la base existe, sinon la copier depuis les assets
    final exists = await databaseExists(path);
    if (!exists) {
      log('Base de données non trouvée, copie depuis assets...');
      try {
        await Directory(dirname(path)).create(recursive: true);
        // Copier depuis assets en utilisant rootBundle
        final data = await rootBundle.load('assets/plantes.db');
        await File(path).writeAsBytes(data.buffer.asUint8List());
      } catch (e) {
        log('Erreur copie base : $e');
      }
    }

    return await openDatabase(path);
  }

  /// Charger toutes les plantes depuis la base SQLite
  Future<List<Plant>> loadPlantsFromDB() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query('plantes');

      List<Plant> plants = [];
      for (var map in maps) {
        plants.add(Plant(
          name: map['nom_complet'] ?? '',
          scientificName: map['nom_latin'],
          sourceUrl: map['url'],
          size: _parseDouble(map['hauteur']),
          heightDescription: map['hauteur'],
          width: map['largeur'],
          growth: map['croissance'],
          exposure: map['exposition'],
          soil: map['type_sol'],
          ph: map['ph_sol'],
          watering: map['humidite_sol'],
          hardiness: map['rusticite'],
          floweringPeriod: map['periode_floraison'],
          inflorescenceType: map['type_inflorescence'],
          persistence: map['persistance_feuillage'],
          foliageColor: map['couleur_feuillage'],
          plantingPeriod: map['periode_plantation'],
          pruning: map['taille'],
          pruningDescription: map['desc_taille'],
          pruningPeriod: map['periode_taille'],
          area: null, // À adapter
          color: map['couleur_fleur'],
          flowerBegin: null, // À adapter
          flowerEnd: null, // À adapter
          fruitBegin: null, // À adapter
          fruitEnd: null, // À adapter
          leavesBegin: null, // À adapter
          leavesEnd: null, // À adapter
          leavesDescription: map['feuillage'], // À adapter
          wish: null, // À adapter
          comment: map['description'],
        ));
      }
      log('${plants.length} plantes chargées depuis SQLite');
      return plants;
    } catch (e) {
      log('Erreur lecture SQLite : $e');
      return [];
    }
  }

  Future<bool> savePlant(Plant plant) async {
    final url = plant.sourceUrl;
    if (url == null || url.isEmpty) {
      throw ArgumentError.value(url, 'plant.sourceUrl', 'Une URL est requise.');
    }

    final db = await database;
    final id = await db.insert(
      'plantes',
      {
        'url': url,
        'nom_complet': plant.name,
        'nom_latin': plant.scientificName,
        'hauteur': plant.heightDescription ?? plant.size?.toString(),
        'largeur': plant.width,
        'croissance': plant.growth,
        'couleur_fleur': plant.color,
        'periode_floraison': plant.floweringPeriod,
        'type_inflorescence': plant.inflorescenceType,
        'persistance_feuillage': plant.persistence,
        'couleur_feuillage': plant.foliageColor,
        'periode_plantation': plant.plantingPeriod,
        'rusticite': plant.hardiness,
        'exposition': plant.exposure,
        'ph_sol': plant.ph,
        'type_sol': plant.soil,
        'humidite_sol': plant.watering,
        'taille': plant.pruning,
        'desc_taille': plant.pruningDescription,
        'periode_taille': plant.pruningPeriod,
        'description': plant.comment,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    return id > 0;
  }

  /// Helper pour parser les doubles depuis la base
  double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      final match =
          RegExp(r'\d+(?:[,.]\d+)?').firstMatch(value.replaceAll(',', '.'));
      return match == null ? null : double.tryParse(match.group(0)!);
    }
    return null;
  }
}
