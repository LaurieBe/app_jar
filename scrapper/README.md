# Recherche de plantes avec le scraper local

L’application Android appelle ce petit serveur local; elle ne lance pas Python elle-même.

1. Installer les dépendances Python du scraper :

   ```powershell
   python -m pip install requests beautifulsoup4 pandas
   ```

2. Vérifier que `scrapper/config.py` existe. Ce fichier est local et ignoré par Git; pour une première installation, le copier depuis `scrapper/config.example.py`.
3. Depuis la racine du dépôt, démarrer le service :

   ```powershell
   python scrapper/api.py
   ```

4. Laisser le serveur actif et lancer l’application sur l’émulateur Android. La recherche en ligne retourne au maximum cinq fiches.

Par défaut, le service écoute uniquement sur l’ordinateur local et Flutter utilise `10.0.2.2`, l’adresse de l’émulateur Android pour joindre le PC hôte.

## Suivre une recherche

- Dans le terminal du serveur, chaque recherche affiche les étapes de réception, d’acceptation, de démarrage, de récupération des fiches et de fin ou d’échec.
- Dans l’application, le statut indique d’abord l’envoi à l’API, puis confirme que l’API a accepté et lancé la recherche. Il affiche ensuite la progression de récupération.
- Si l’application ne reçoit aucune confirmation dans les 8 secondes, elle affiche une erreur de connexion et permet de réessayer. Le scraper continue ensuite côté API et ne bloque plus la connexion mobile pendant toute la durée de la recherche.

## Utiliser un téléphone physique

1. Connecter le téléphone et le PC au même réseau Wi-Fi.
2. Dans PowerShell, depuis la racine du projet, démarrer l’API en écoutant sur le réseau local :

   ```powershell
   $env:SCRAPER_API_HOST = '0.0.0.0'
   python .\scrapper\api.py
   ```

3. Récupérer l’adresse IPv4 locale du PC avec `ipconfig`, puis autoriser le port TCP `8765` dans le pare-feu Windows uniquement sur le réseau privé utilisé.
4. Dans les arguments de lancement Flutter, indiquer l’adresse du PC :

   ```text
   --dart-define=PLANT_SCRAPER_BASE_URL=http://192.168.1.20:8765
   ```

   Remplacer `192.168.1.20` par l’adresse réelle du PC, puis relancer complètement l’application pour appliquer la valeur de compilation.

Le service fournit aussi une estimation du temps basée sur le nombre maximal de fiches et le délai configuré entre les requêtes; le temps réseau réel peut être plus long. Cette API de développement n’offre pas d’authentification et utilise HTTP : ne l’exposez pas à Internet ni à un réseau non fiable. Pour une application publiée, utiliser un service hébergé et sécurisé.
