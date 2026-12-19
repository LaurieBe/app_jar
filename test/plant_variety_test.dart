import 'package:app_jar/plant_variety.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fromMap preserves SQLite identity and parses numeric fields', () {
    final variety = PlantVariety.fromMap({
      'id': 7,
      'nom_complet': 'Rosier',
      'url': 'https://example.test/rosier',
      'hauteur_min_m': '1,20',
      'rusticite_celsius': -18.5,
    });

    expect(variety.id, 7);
    expect(variety.name, 'Rosier');
    expect(variety.sourceUrl, 'https://example.test/rosier');
    expect(variety.heightMinimumMeters, 1.2);
    expect(variety.hardinessTemperatureCelsius, -18.5);
  });

  test('fromMap preserves negative numbers supplied as text', () {
    final variety = PlantVariety.fromMap({
      'id': 8,
      'nom_complet': 'Froid',
      'rusticite_celsius': '-18,5',
    });

    expect(variety.hardinessTemperatureCelsius, -18.5);
  });
}
