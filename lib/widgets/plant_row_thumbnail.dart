import 'package:flutter/material.dart';

/// Vignette de plante « pleine hauteur » pour les tuiles de liste.
///
/// À placer dans un [Stack] via [Positioned] (left/top/bottom + width) pour
/// qu'elle occupe toute la hauteur de la tuile et reste collée au bord
/// gauche. Le [Stack] se dimensionne sur le contenu textuel, l'image suit.
class PlantRowThumbnail extends StatelessWidget {
  const PlantRowThumbnail({
    required this.imageUrl,
    this.width = 72,
    this.borderRadius,
    super.key,
  });

  final String? imageUrl;
  final double width;

  /// Arrondi à appliquer sur l'image elle-même, pour les conteneurs qui ne
  /// découpent pas leurs coins (OpenContainer ne clippe pas son enfant).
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

      return Image.network(
        url,
        fit: BoxFit.cover,
        cacheWidth: (width * 3).round(),
        filterQuality: FilterQuality.low,
        loadingBuilder: (context, child, loadingProgress) =>
            loadingProgress == null ? child : placeholder(),
        errorBuilder: (context, error, stackTrace) => placeholder(),
      );
    }

    return SizedBox(
      width: width,
      child: borderRadius == null
          ? content()
          : ClipRRect(borderRadius: borderRadius!, child: content()),
    );
  }
}
