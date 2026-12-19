import 'dart:io';

import 'package:app_jar/database_helper.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('upgrade enables cascade deletes for migrated individuals', () async {
    final tempDir = await Directory.systemTemp.createTemp();
    addTearDown(() => tempDir.delete(recursive: true));
    final databasePath = path.join(tempDir.path, 'databases', 'plantes.db');
    await Directory(path.dirname(databasePath)).create(recursive: true);

    final legacyDb = await openDatabase(
      databasePath,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE plantes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            url TEXT UNIQUE,
            nom_complet TEXT,
            hauteur TEXT,
            largeur TEXT,
            rusticite TEXT,
            taille TEXT,
            desc_taille TEXT
          )
        ''');
      },
    );
    final varietyId = await legacyDb.insert('plantes', {
      'url': 'https://example.test/rosier',
      'nom_complet': 'Rosier',
    });
    await legacyDb.close();

    const pathProviderChannel = MethodChannel(
      'plugins.flutter.io/path_provider',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(pathProviderChannel, (call) async {
      if (call.method == 'getApplicationDocumentsDirectory') {
        return tempDir.path;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(pathProviderChannel, null),
    );

    final db = await DatabaseHelper().database;
    addTearDown(() => db.close());

    expect(await db.query('plant_individuals'), hasLength(1));
    await db.delete('plantes', where: 'id = ?', whereArgs: [varietyId]);
    expect(await db.query('plant_individuals'), isEmpty);
  });
}
