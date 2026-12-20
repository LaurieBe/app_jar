import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:io';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_data.dart';
import 'package:app_jar/plant_database_migration.dart';
import 'package:app_jar/plant_zone_migration.dart';
import 'package:app_jar/plant_individual.dart';
import 'package:app_jar/plant_read_repository.dart';
import 'package:app_jar/plant_variety.dart';
import 'dart:developer';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class DatabaseHelper {
  static const _databaseVersion = 5;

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
        final data = await rootBundle.load('assets/plantes.db');
        await File(path).writeAsBytes(data.buffer.asUint8List());
      } catch (error, stackTrace) {
        log(
          'Erreur lors de la copie de la base SQLite depuis les assets.',
          error: error,
          stackTrace: stackTrace,
        );
        rethrow;
      }
    }

    return _openDatabase(path);
  }

  Future<Database> _openDatabase(String path) async {
    final db = await openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        await _ensureImageUrlColumn(db);
        await _ensureNormalizedPlantColumns(db);
        if (oldVersion < _databaseVersion) {
          await _normalizeExistingPlants(db);
          if (isPlantIndividualMigrationNeeded(oldVersion)) {
            await PlantDatabaseMigration.migrate(db);
          }
          if (isZoneMigrationNeeded(oldVersion)) {
            await PlantZoneMigration.migrate(db);
          }
        }
      },
    );
    await _ensureImageUrlColumn(db);
    await _ensureParfumColumn(db);
    await _ensureNormalizedPlantColumns(db);
    return db;
  }

  Future<void> _ensureImageUrlColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(plantes)');
    if (!columns.any((column) => column['name'] == 'image_url')) {
      await db.execute('ALTER TABLE plantes ADD COLUMN image_url TEXT');
    }
  }

  Future<void> _ensureParfumColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(plantes)');
    if (!columns.any((column) => column['name'] == 'parfum')) {
      await db.execute('ALTER TABLE plantes ADD COLUMN parfum TEXT');
    }
  }

  Future<void> _ensureNormalizedPlantColumns(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(plantes)');
    final columnNames = columns.map((column) => column['name']).toSet();
    if (!columnNames.contains('hauteur_min_m')) {
      await db.execute('ALTER TABLE plantes ADD COLUMN hauteur_min_m REAL');
    }
    if (!columnNames.contains('hauteur_max_m')) {
      await db.execute('ALTER TABLE plantes ADD COLUMN hauteur_max_m REAL');
    }
    if (!columnNames.contains('rusticite_label')) {
      await db.execute('ALTER TABLE plantes ADD COLUMN rusticite_label TEXT');
    }
    if (!columnNames.contains('rusticite_celsius')) {
      await db.execute('ALTER TABLE plantes ADD COLUMN rusticite_celsius REAL');
    }
  }

  Future<void> _normalizeExistingPlants(Database db) async {
    await db.transaction((transaction) async {
      final rows = await transaction.query(
        'plantes',
        columns: [
          'id',
          'nom_complet',
          'hauteur',
          'largeur',
          'rusticite',
          'taille',
          'desc_taille',
        ],
      );
      for (final row in rows) {
        final plant = PlantDataNormalizer.normalize(
          Plant(
            name: row['nom_complet']?.toString() ?? '',
            heightDescription: row['hauteur']?.toString(),
            width: row['largeur']?.toString(),
            hardiness: row['rusticite']?.toString(),
            pruning: row['taille']?.toString(),
            pruningDescription: row['desc_taille']?.toString(),
          ),
        );
        await transaction.update(
          'plantes',
          {
            'hauteur': plant.heightDescription,
            'hauteur_min_m': plant.heightMinimumMeters,
            'hauteur_max_m': plant.heightMaximumMeters,
            'largeur': plant.width,
            'rusticite': plant.hardiness,
            'rusticite_label': plant.hardinessLabel,
            'rusticite_celsius': plant.hardinessTemperatureCelsius,
            'taille': plant.pruning,
            'desc_taille': plant.pruningDescription,
          },
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
    });
  }

  Future<List<PlantVariety>> loadPlantVarietiesFromDB() async {
    return PlantReadRepository(await database).loadVarieties();
  }

  Future<List<PlantIndividual>> loadPlantIndividualsFromDB() async {
    return PlantReadRepository(await database).loadIndividuals();
  }

  Future<List<Plant>> loadPlantsFromDB() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('plantes');

    final plants = <Plant>[];
    for (final map in maps) {
      plants.add(
        Plant(
          name: map['nom_complet'] ?? '',
          scientificName: map['nom_latin'],
          sourceUrl: map['url'],
          imageUrl: map['image_url'],
          heightDescription: map['hauteur'],
          heightMinimumMeters: _parseDouble(map['hauteur_min_m']),
          heightMaximumMeters: _parseDouble(map['hauteur_max_m']),
          width: map['largeur'],
          growth: map['croissance'],
          exposure: map['exposition'],
          soil: map['type_sol'],
          ph: map['ph_sol'],
          watering: map['humidite_sol'],
          hardiness: map['rusticite'],
          hardinessLabel: map['rusticite_label'],
          hardinessTemperatureCelsius: _parseDouble(map['rusticite_celsius']),
          floweringPeriod: map['periode_floraison'],
          inflorescenceType: map['type_inflorescence'],
          persistence: map['persistance_feuillage'],
          foliageColor: map['couleur_feuillage'],
          plantingPeriod: map['periode_plantation'],
          pruning: map['taille'],
          pruningDescription: map['desc_taille'],
          pruningPeriod: map['periode_taille'],
          area: null,
          color: map['couleur_fleur'],
          flowerScent: map['parfum'],
          flowerBegin: null,
          flowerEnd: null,
          fruitBegin: null,
          fruitEnd: null,
          leavesBegin: null,
          leavesEnd: null,
          leavesDescription: map['feuillage'],
          wish: null,
          comment: map['description'],
        ),
      );
    }

    log('${plants.length} plantes chargées depuis SQLite');
    return plants;
  }

  Future<bool> savePlant(Plant plant) async {
    final normalizedPlant = PlantDataNormalizer.normalize(plant);
    final url = normalizedPlant.sourceUrl;
    if (url == null || url.isEmpty) {
      throw ArgumentError.value(url, 'plant.sourceUrl', 'Une URL est requise.');
    }

    final db = await database;
    return db.transaction((transaction) async {
      final id = await transaction.insert('plantes', {
        'url': url,
        'image_url': normalizedPlant.imageUrl,
        'nom_complet': normalizedPlant.name,
        'nom_latin': normalizedPlant.scientificName,
        'hauteur': normalizedPlant.heightDescription,
        'hauteur_min_m': normalizedPlant.heightMinimumMeters,
        'hauteur_max_m': normalizedPlant.heightMaximumMeters,
        'largeur': normalizedPlant.width,
        'croissance': normalizedPlant.growth,
        'couleur_fleur': normalizedPlant.color,
        'parfum': normalizedPlant.flowerScent,
        'periode_floraison': normalizedPlant.floweringPeriod,
        'type_inflorescence': normalizedPlant.inflorescenceType,
        'persistance_feuillage': normalizedPlant.persistence,
        'couleur_feuillage': normalizedPlant.foliageColor,
        'periode_plantation': normalizedPlant.plantingPeriod,
        'rusticite': normalizedPlant.hardiness,
        'rusticite_label': normalizedPlant.hardinessLabel,
        'rusticite_celsius': normalizedPlant.hardinessTemperatureCelsius,
        'exposition': normalizedPlant.exposure,
        'ph_sol': normalizedPlant.ph,
        'type_sol': normalizedPlant.soil,
        'humidite_sol': normalizedPlant.watering,
        'taille': normalizedPlant.pruning,
        'desc_taille': normalizedPlant.pruningDescription,
        'periode_taille': normalizedPlant.pruningPeriod,
        'description': normalizedPlant.comment,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      if (id <= 0) return false;

      await transaction.insert('plant_individuals', {'variety_id': id});
      return true;
    });
  }

  Future<bool> deletePlantBySourceUrl(String sourceUrl) async {
    if (sourceUrl.trim().isEmpty) {
      throw ArgumentError.value(sourceUrl, 'sourceUrl', 'Une URL est requise.');
    }

    final db = await database;
    final deletedRows = await db.delete(
      'plantes',
      where: 'url = ?',
      whereArgs: [sourceUrl],
    );
    return deletedRows > 0;
  }

  /// Helper pour parser les doubles depuis la base
  double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      final match = RegExp(
        r'\d+(?:[,.]\d+)?',
      ).firstMatch(value.replaceAll(',', '.'));
      return match == null ? null : double.tryParse(match.group(0)!);
    }
    return null;
  }
}
