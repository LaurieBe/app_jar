import 'package:app_jar/weather_service.dart';
import 'package:flutter/material.dart';

/// Palette « froid » à 4 niveaux, partagée par le résumé, les cartes des
/// 4 jours, les badges et les cartes de plantes de la page alerte.
///
/// Le bleu du thème reste l'état serein, l'ambre du `tertiaryContainer`
/// signale la vigilance, le `errorContainer` l'alerte de gel, et l'orange
/// soutenu est réservé au cas extrême (minimale ≤ seuil − 5°).
class FrostPalette {
  const FrostPalette({required this.background, required this.content});

  final Color background;
  final Color content;

  static const extremeBackground = Color(0xFFF57C00);
  static const extremeContent = Color(0xFF2D1600);

  static FrostPalette forLevel(
    ColorScheme colors,
    PlantWeatherRiskLevel level,
  ) {
    switch (level) {
      case PlantWeatherRiskLevel.moderate:
        return FrostPalette(
          background: colors.tertiaryContainer,
          content: colors.onTertiaryContainer,
        );
      case PlantWeatherRiskLevel.high:
        return FrostPalette(
          background: colors.errorContainer,
          content: colors.onErrorContainer,
        );
      case PlantWeatherRiskLevel.extreme:
        return const FrostPalette(
          background: extremeBackground,
          content: extremeContent,
        );
    }
  }

  /// Niveau de risque le plus sévère d'une liste, ou null si aucun risque.
  static PlantWeatherRiskLevel? worstLevel(
    Iterable<PlantWeatherRiskLevel> levels,
  ) {
    PlantWeatherRiskLevel? worst;
    for (final level in levels) {
      if (worst == null || level.index > worst.index) worst = level;
    }
    return worst;
  }
}
