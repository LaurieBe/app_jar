# Scraping de plantes - Direct dans l'app

L'application Flutter scrape directement le site `promessedefleurs.com` depuis le téléphone. Aucune API Python ou serveur local n'est nécessaire.

## Architecture

```
Application Flutter (téléphone)
         │
         ├── Requêtes HTTP directes vers promessedefleurs.com
         ├── Parsing HTML/JSON en Dart
         └── Affichage des résultats
```

Le scraper est implémenté dans `lib/plant_direct_scraper.dart` et utilisé par `lib/plant_scraper_api.dart`.

## Utilisation

1. Lancer l'application sur le téléphone ou l'émulateur
2. Accéder à la recherche en ligne depuis l'accueil
3. Saisir un nom de plante et lancer la recherche
4. L'app scrape directement le site et affiche les résultats

## Notes techniques

- Délai de 1 seconde entre les requêtes pour respecter le site
- Timeout de 15 secondes par requête
- Limitation à 5 résultats par recherche
- Les données sont extraites via parsing HTML (sélecteurs CSS)

## Ancien système (obsolète)

L'ancienne architecture utilisait une API Python (`scrapper/api.py`) sur PC. Ce dossier est conservé pour référence mais n'est plus utilisé par l'application.
