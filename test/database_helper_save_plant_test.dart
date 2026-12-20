import 'dart:io';

import 'package:app_jar/database_helper.dart';
import 'package:app_jar/plant.dart';
import 'package:app_jar/plant_read_repository.dart';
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

  test(
    'savePlant makes a newly added plant available in zone picker',
    () async {
      final tempDir = await Directory.systemTemp.createTemp();
      addTearDown(() => tempDir.delete(recursive: true));
      final databasePath = path.join(tempDir.path, 'databases', 'plantes.db');
      await Directory(path.dirname(databasePath)).create(recursive: true);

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

      final helper = DatabaseHelper();
      final db = await helper.database;
      addTearDown(() => db.close());

      const url = 'https://example.test/litchi-chinensis-kwai';
      final wasInserted = await helper.savePlant(
        const Plant(name: 'Litchi chinensis Kwai', sourceUrl: url),
      );

      expect(wasInserted, isTrue);
      final individuals = await PlantReadRepository(
        db,
      ).loadIndividualsWithZones();
      expect(
        individuals
            .where(
              (iwz) => iwz.individual.variety.name == 'Litchi chinensis Kwai',
            )
            .length,
        1,
      );
    },
  );
}
