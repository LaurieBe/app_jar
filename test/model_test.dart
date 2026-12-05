import 'package:app_jar/model.dart';
import 'package:app_jar/plant.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('updates plant state through notifying model methods', () {
    final model = AppModel();
    var notificationCount = 0;
    model.addListener(() => notificationCount++);

    const rose = Plant(name: 'Rose', sourceUrl: 'https://example.test/rose');
    model.replacePlants([rose]);
    model.addPlant(rose);
    model.addPlant(
      const Plant(name: 'Menthe', sourceUrl: 'https://example.test/menthe'),
    );

    expect(model.plantList.map((plant) => plant.name), ['Rose', 'Menthe']);
    expect(notificationCount, 2);
    expect(
      () => model.plantList.add(const Plant(name: 'Thym')),
      throwsUnsupportedError,
    );
  });
}
