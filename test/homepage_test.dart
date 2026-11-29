import 'package:app_jar/homepage.dart';
import 'package:app_jar/model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('shows app version and build number on the home page',
      (tester) async {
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
  });
}
