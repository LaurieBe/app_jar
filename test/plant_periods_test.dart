import 'package:app_jar/plant_periods.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'flowering periods support month ranges, seasons, and abbreviations',
    () {
      expect(floweringMonthsForPeriod('Juin à Août'), {6, 7, 8});
      expect(floweringMonthsForPeriod('Novembre à Février'), {11, 12, 1, 2});
      expect(floweringMonthsForPeriod('jul-sep'), {7, 8, 9});
      expect(floweringMonthsForPeriod('Printemps, automne'), {
        3,
        4,
        5,
        9,
        10,
        11,
      });
      expect(floweringMonthsForPeriod('Toute l’année'), {
        1,
        2,
        3,
        4,
        5,
        6,
        7,
        8,
        9,
        10,
        11,
        12,
      });
    },
  );
}
