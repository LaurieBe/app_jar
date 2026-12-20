import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Vignette carrée de plante, format unique utilisé dans toute l'app
/// (liste de plantes, page événements, carte d'alerte météo).
class PlantRowThumbnail extends StatelessWidget {
  const PlantRowThumbnail({
    required this.imageUrl,
    this.width = 56,
    this.borderRadius,
    super.key,
  });

  final String? imageUrl;
  final double width;

  /// Arrondi spécifique ; par défaut le rayon commun (12).
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final url = imageUrl?.trim();

    Widget placeholder() {
      return ColoredBox(
        color: colors.primaryContainer,
        child: Center(
          child: Icon(Icons.eco_outlined, color: colors.primary, size: 28),
        ),
      );
    }

    Widget content() {
      if (url == null || url.isEmpty) return placeholder();
      final uri = Uri.tryParse(url);
      if (uri == null ||
          !const {'http', 'https'}.contains(uri.scheme) ||
          uri.host.isEmpty) {
        return placeholder();
      }

      return Image(
        image: ResizeImage(
          CachedNetworkImageProvider(url),
          width: (width * 3).round(),
        ),
        fit: BoxFit.cover,
        gaplessPlayback: true,
        filterQuality: FilterQuality.low,
        loadingBuilder: (context, child, loadingProgress) =>
            loadingProgress == null ? child : placeholder(),
        errorBuilder: (context, error, stackTrace) => placeholder(),
      );
    }

    final radius = borderRadius ?? BorderRadius.circular(12);
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(width: width, height: width, child: content()),
    );
  }
}
