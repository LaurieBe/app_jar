import 'package:app_jar/widgets/plant_row_thumbnail.dart';
import 'package:app_jar/widgets/plant_thumbnail.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('plant hero uses a persistent network image provider', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PlantThumbnail(imageUrl: 'https://example.test/plant.jpg'),
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    final resize = _resizeImage(image);
    final provider = resize.imageProvider;
    expect(provider, isA<CachedNetworkImageProvider>());
    final cachedProvider = provider as CachedNetworkImageProvider;
    expect(cachedProvider.url, 'https://example.test/plant.jpg');
    expect(cachedProvider.maxWidth, isNull);
    expect(resize.width, 720);
    expect(image.gaplessPlayback, isTrue);
  });

  testWidgets('plant row thumbnail uses a persistent network image provider', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PlantRowThumbnail(imageUrl: 'https://example.test/plant.jpg'),
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    final resize = _resizeImage(image);
    final provider = resize.imageProvider;
    expect(provider, isA<CachedNetworkImageProvider>());
    final cachedProvider = provider as CachedNetworkImageProvider;
    expect(cachedProvider.url, 'https://example.test/plant.jpg');
    expect(cachedProvider.maxWidth, isNull);
    expect(resize.width, 168);
    expect(image.gaplessPlayback, isTrue);
  });
}

ResizeImage _resizeImage(Image image) => image.image as ResizeImage;
