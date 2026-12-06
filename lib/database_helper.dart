import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:io';
import 'package:app_jar/plant.dart';
import 'dart:developer';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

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
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      const path = 'plantes.db';

      if (!await databaseExists(path)) {
        final data = await rootBundle.load('assets/plantes.db');
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        await databaseFactory.writeDatabaseBytes(path, bytes);
      }

      final db = await openDatabase(path);
      await _ensureImageUrlColumn(db);
      return db;
    }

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

    final db = await openDatabase(path);
    await _ensureImageUrlColumn(db);
    return db;
  }

  Future<void> _ensureImageUrlColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(plantes)');
    if (!columns.any((column) => column['name'] == 'image_url')) {
      await db.execute('ALTER TABLE plantes ADD COLUMN image_url TEXT');
    }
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
          area: null,
          color: map['couleur_fleur'],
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
    final url = plant.sourceUrl;
    if (url == null || url.isEmpty) {
      throw ArgumentError.value(url, 'plant.sourceUrl', 'Une URL est requise.');
    }

    final db = await database;
    final id = await db.insert('plantes', {
      'url': url,
      'image_url': plant.imageUrl,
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
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    return id > 0;
  }

  Future<bool> deletePlantBySourceUrl(String sourceUrl) async {
    if (sourceUrl.trim().isEmpty) {
      throw ArgumentError.value(
        sourceUrl,
        'sourceUrl',
        'Une URL est requise.',
      );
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
