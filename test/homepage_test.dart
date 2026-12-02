import 'package:app_jar/homepage.dart';
import 'package:app_jar/model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('shows app version and build number on the home page',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    PackageInfo.setMockInitialValues(
      appName: "Lil'garden",
      packageName: 'app_jar',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppModel(),
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('v1.0.0+1'), findsOneWidget);
    expect(find.text('Plantes'), findsOneWidget);
    expect(find.text('Zones'), findsOneWidget);
    expect(
      (tester.widget<GridView>(find.byType(GridView)).gridDelegate
              as SliverGridDelegateWithFixedCrossAxisCount)
          .crossAxisCount,
      2,
    );

    final plantCard = find
        .ancestor(of: find.text('Plantes'), matching: find.byType(Card))
        .first;
    expect(
      find.descendant(of: plantCard, matching: find.byType(Column)),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
