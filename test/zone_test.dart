import 'package:flutter_test/flutter_test.dart';
import 'package:app_jar/zone.dart';

void main() {
  group('Zone', () {
    test('fromMap parse un JSON array avec plusieurs valeurs', () {
      final map = {
        'id': 1,
        'name': 'Test Zone',
        'description': 'A test zone',
        'setting': 'outdoor',
        'exposure': '["soleil", "mi-ombre"]',
        'soil_type': '["argileux", "limon"]',
        'soil_ph': '["acide", "neutre"]',
        'soil_moisture': '["frais", "humide"]',
        'has_automatic_watering': 1,
        'is_default': 0,
      };

      final zone = Zone.fromMap(map);

      expect(zone.id, 1);
      expect(zone.name, 'Test Zone');
      expect(zone.description, 'A test zone');
      expect(zone.setting, 'outdoor');
      expect(zone.exposure, ['soleil', 'mi-ombre']);
      expect(zone.soilType, ['argileux', 'limon']);
      expect(zone.soilPh, ['acide', 'neutre']);
      expect(zone.soilMoisture, ['frais', 'humide']);
      expect(zone.hasAutomaticWatering, 1);
      expect(zone.isDefault, false);
    });

    test('fromMap gère les valeurs null', () {
      final map = {
        'id': 2,
        'name': 'Null Zone',
        'description': null,
        'setting': 'indoor',
        'exposure': null,
        'soil_type': null,
        'soil_ph': null,
        'soil_moisture': null,
        'has_automatic_watering': null,
        'is_default': 1,
      };

      final zone = Zone.fromMap(map);

      expect(zone.id, 2);
      expect(zone.name, 'Null Zone');
      expect(zone.description, isNull);
      expect(zone.setting, 'indoor');
      expect(zone.exposure, isNull);
      expect(zone.soilType, isNull);
      expect(zone.soilPh, isNull);
      expect(zone.soilMoisture, isNull);
      expect(zone.hasAutomaticWatering, isNull);
      expect(zone.isDefault, true);
    });

    test('fromMap gère un JSON array vide', () {
      final map = {
        'id': 3,
        'name': 'Empty Zone',
        'description': 'Empty',
        'setting': 'outdoor',
        'exposure': '[]',
        'soil_type': '[]',
        'soil_ph': '[]',
        'soil_moisture': '[]',
        'has_automatic_watering': 0,
        'is_default': 0,
      };

      final zone = Zone.fromMap(map);

      expect(zone.exposure, isEmpty);
      expect(zone.soilType, isEmpty);
      expect(zone.soilPh, isEmpty);
      expect(zone.soilMoisture, isEmpty);
    });

    test('toMap sérialise correctement les listes en JSON', () {
      const zone = Zone(
        id: 1,
        name: 'Test Zone',
        description: 'A test zone',
        setting: 'outdoor',
        exposure: ['soleil', 'mi-ombre'],
        soilType: ['argileux'],
        soilPh: null,
        soilMoisture: ['frais', 'humide'],
        hasAutomaticWatering: 1,
        isDefault: false,
      );

      final map = zone.toMap();

      expect(map['id'], 1);
      expect(map['name'], 'Test Zone');
      expect(map['description'], 'A test zone');
      expect(map['setting'], 'outdoor');
      expect(map['exposure'], '["soleil","mi-ombre"]');
      expect(map['soil_type'], '["argileux"]');
      expect(map['soil_ph'], isNull);
      expect(map['soil_moisture'], '["frais","humide"]');
      expect(map['has_automatic_watering'], 1);
      expect(map['is_default'], 0);
    });

    test('toMap gère les listes null', () {
      const zone = Zone(
        id: 2,
        name: 'Null Zone',
        setting: 'indoor',
        exposure: null,
        soilType: null,
        soilPh: null,
        soilMoisture: null,
        hasAutomaticWatering: null,
        isDefault: true,
      );

      final map = zone.toMap();

      expect(map['exposure'], isNull);
      expect(map['soil_type'], isNull);
      expect(map['soil_ph'], isNull);
      expect(map['soil_moisture'], isNull);
      expect(map['has_automatic_watering'], isNull);
      expect(map['is_default'], 1);
    });
  });
}
