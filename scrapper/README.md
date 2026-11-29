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

4. Laisser le serveur actif et lancer l’application sur l’émulateur Android. La recherche en ligne retourne au maximum cinq fiches et peut prendre quelques secondes par résultat.

Le service écoute uniquement sur l’ordinateur local et utilise `10.0.2.2` côté émulateur. Il fournit aussi une estimation du temps basée sur le nombre maximal de fiches et le délai configuré entre les requêtes; le temps réseau réel peut être plus long. Cette configuration sert au développement local; elle n’est pas destinée à une application publiée ni à un téléphone physique.
