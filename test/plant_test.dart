import 'package:app_jar/plant.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uses the original height and unit, formatting it for display', () {
    expect(
      const Plant(name: 'Rose', size: 0.9, heightDescription: '90 cm')
          .sizeLabel,
      '90 cm',
    );
    expect(
      const Plant(name: 'Magnolia', size: 1.2, heightDescription: '1.20 m')
          .sizeLabel,
      '1,20 m',
    );
    expect(
      const Plant(name: 'Chêne', size: 3, heightDescription: '3,0 m').sizeLabel,
      '3 m',
    );
  });

  test('formats numeric-only heights with appropriate units', () {
    expect(const Plant(name: 'Rose', size: 0.9).sizeLabel, '90 cm');
    expect(const Plant(name: 'Magnolia', size: 1.2).sizeLabel, '1,20 m');
    expect(const Plant(name: 'Chêne', size: 3).sizeLabel, '3 m');
  });
}
