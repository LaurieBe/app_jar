import 'package:sqflite/sqflite.dart';

bool isPlantIndividualMigrationNeeded(int oldVersion) => oldVersion < 3;

class PlantDatabaseMigration {
  const PlantDatabaseMigration._();

  static Future<void> migrate(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
    await db.transaction((transaction) async {
      await transaction.execute('''
        CREATE TABLE IF NOT EXISTS plant_individuals (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          variety_id INTEGER NOT NULL,
          area TEXT,
          wish TEXT,
          FOREIGN KEY (variety_id) REFERENCES plantes(id) ON DELETE CASCADE
        )
      ''');

      final columns = await transaction.rawQuery('PRAGMA table_info(plantes)');
      final columnNames = columns
          .map((column) => column['name']?.toString())
          .whereType<String>()
          .toSet();
      final areaExpression = columnNames.contains('area')
          ? 'plantes.area'
          : 'NULL';
      final wishExpression = columnNames.contains('wish')
          ? 'plantes.wish'
          : 'NULL';

      await transaction.execute('''
        INSERT INTO plant_individuals (variety_id, area, wish)
        SELECT plantes.id, $areaExpression, $wishExpression
        FROM plantes
        WHERE NOT EXISTS (
          SELECT 1
          FROM plant_individuals
          WHERE plant_individuals.variety_id = plantes.id
        )
      ''');
    });
  }
}
