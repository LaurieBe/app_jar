import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class PlantThumbnail extends StatelessWidget {
  const PlantThumbnail({required this.imageUrl, super.key});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: double.infinity,
          height: 220,
          child: Image(
            image: ResizeImage(
              CachedNetworkImageProvider(imageUrl),
              width: 720,
            ),
            key: const ValueKey('plant-thumbnail'),
            fit: BoxFit.cover,
            gaplessPlayback: true,
            filterQuality: FilterQuality.low,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return const Center(child: CircularProgressIndicator());
            },
            errorBuilder: (context, error, stackTrace) {
              return const Center(
                child: Icon(Icons.image_not_supported_outlined),
              );
            },
          ),
        ),
      ),
    );
  }
}
