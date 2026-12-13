"""
Scraper de fiches plantes
=================================================
Auteur : app_jar project
Usage  : python scraper_plantes.py

Ce script :
  1. Scrape une ou plusieurs fiches plantes à partir d'une recherche (cf. fichier config.py)
  2. Nettoie et structure les données avec pandas
  3. Stocke tout dans une base SQLite locale (plantes.db)

Dépendances :
  pip install requests beautifulsoup4 pandas
"""

import requests
from bs4 import BeautifulSoup
import pandas as pd
from collections.abc import Callable
from html import unescape
import sqlite3
import time
import re
import os
from urllib.parse import urljoin, urlsplit
from config import SEARCH_BASE_URL, HEADERS, DELAI_ENTRE_REQUETES, DB_PATH, SEARCH_TEXT

# ─────────────────────────────────────────────
# CONFIGURATION
# ─────────────────────────────────────────────
# Les configurations sont chargées depuis config.py

# ─────────────────────────────────────────────
# LISTE DES URLs À SCRAPER
# ─────────────────────────────────────────────

def _get_product_suggestions(search_text: str) -> list[dict]:
    response = requests.get(
        SEARCH_BASE_URL,
        params={"q": search_text},
        headers=HEADERS,
        timeout=15,
    )
    response.raise_for_status()
    data = response.json()
    if not isinstance(data, list):
        raise ValueError("Le service de recherche a retourné un format invalide.")
    return [
        item
        for item in data
        if isinstance(item, dict)
        and item.get("type") == "product"
        and isinstance(item.get("url"), str)
    ]


def get_urls_from_search(search_text: str) -> list[str]:
    return [item["url"] for item in _get_product_suggestions(search_text)]


def _select_srcset_image(srcset: str) -> str | None:
    candidates = []
    for source in srcset.split(","):
        parts = source.strip().split()
        if len(parts) < 2:
            continue
        width = re.fullmatch(r"(\d+)w", parts[1])
        if width:
            candidates.append((int(width.group(1)), parts[0]))

    if not candidates:
        return None

    small_candidates = [item for item in candidates if item[0] <= 720]
    if small_candidates:
        return max(small_candidates, key=lambda item: item[0])[1]
    return min(candidates, key=lambda item: item[0])[1]


def _extract_image_url(soup: BeautifulSoup, page_url: str) -> str | None:
    image = soup.find("img", attrs={"itemprop": "image"})
    image_url = None
    if image:
        image_url = (
            _select_srcset_image(image.get("data-srcset") or image.get("srcset"))
            or image.get("data-src")
            or image.get("src")
        )

    if not image_url:
        for attributes in (
            {"property": "og:image:secure_url"},
            {"property": "og:image"},
            {"name": "twitter:image"},
        ):
            meta = soup.find("meta", attrs=attributes)
            if meta and meta.get("content"):
                image_url = meta["content"]
                break

    if not image_url:
        return None

    image_url = urljoin(page_url, image_url.strip())
    parsed_url = urlsplit(image_url)
    if parsed_url.scheme != "https" or not parsed_url.netloc:
        return None
    return image_url


def rechercher_candidats(
    search_text: str,
    limit: int | None = None,
) -> list[dict[str, str]]:
    search_text = search_text.strip()
    if not search_text:
        raise ValueError("Le texte de recherche ne peut pas être vide.")
    if limit is not None and limit <= 0:
        return []

    catalogue_host = urlsplit(SEARCH_BASE_URL).hostname
    candidates = []
    for item in _get_product_suggestions(search_text):
        name = item.get("title")
        url = item["url"]
        parsed_url = urlsplit(url)
        if (
            not isinstance(name, str)
            or not name.strip()
            or parsed_url.scheme != "https"
            or parsed_url.hostname != catalogue_host
        ):
            continue

        candidates.append({"name": unescape(name).strip(), "url": url})
        if limit is not None and len(candidates) >= limit:
            break

    return candidates


# ─────────────────────────────────────────────
# SCRAPING D'UNE FICHE PLANTE
# ─────────────────────────────────────────────

def scraper_fiche(url: str) -> dict | None:
    """
    Récupère et analyse une fiche plante depuis son URL.
    Retourne un dictionnaire avec toutes les caractéristiques trouvées,
    ou None si la page n'a pas pu être chargée.
    """
    print(f"\nScraping : {url}")

    try:
        response = requests.get(url, headers=HEADERS, timeout=15)
        print(f"  [OK] Page chargée avec succès (code {response.status_code})")
        response.raise_for_status()
    except requests.RequestException as e:
        print(f"  [ERREUR] Erreur de connexion : {e}")
        return None

    soup = BeautifulSoup(response.text, "html.parser")

    plante = {"url": url}
    plante["image_url"] = _extract_image_url(soup, url)

    # ── Nom de la plante ──────────────────────────────────────────────
    h1 = soup.find("h1")
    plante["nom_complet"] = h1.get_text(strip=True) if h1 else None
    print(f"  Nom complet : {plante['nom_complet']}")

    # Nom Latin
    h2 = soup.find("h2")
    if h2:
        span = h2.find("span")
        if span:
            span.decompose()
    plante["nom_latin"] = h2.get_text(strip=True) if h2 else None

    # ── Caractéristiques techniques ───────────────────────────────────

    champs_cibles = {
        "hauteur":              ["hauteur à maturité"],
        "largeur":              ["largeur à maturité"],
        "croissance":           ["croissance"],
        "couleur_fleur":        ["fleur de couleur"],
        "parfum":               ["parfum"],
        "periode_floraison":    ["période de floraison"],
        "type_inflorescence":   ["inflorescence"],
        "persistance_feuillage":["persistance feuillage"],
        "couleur_feuillage":    ["feuillage de couleur"],
        "periode_plantation":   ["période de plantation"],
        "rusticite":            ["rusticité"],
        "exposition":           ["exposition"],
        "ph_sol":               ["ph du sol"],
        "type_sol":             ["type de sol"],
        "humidite_sol":         ["humidité du sol"],
        "desc_taille":          ["descriptif taille"],
        "periode_taille":       ["période de taille"],
        "taille":               ["taille"],
    }

    # Initialisation à None
    for champ in champs_cibles:
        plante[champ] = None

    # Recherche dans le corps de page, les éléments de type tableau ou liste de specs
    try:
        main_content = soup.body.main if soup.body and soup.body.main else soup.body
        if main_content:
            # Chercher les éléments avec id="description" ET id="instruction"
            desc_elements = []
            for element_id in ["description", "instruction"]:
                elem = main_content.find(id=element_id)
                if elem:
                    desc_elements.append(elem)
            
            for desc_elem in desc_elements:
                elements = desc_elem.find_all(class_="u-alternate-rows")
                #extraction des spans qui contiennent les caractéristiques
                for rows in elements:
                    spans = rows.find_all("span")
                    #extraction du texte de chaque span et recherche des mots-clés
                    for el in spans:
                        texte = el.get_text(separator=" ", strip=True).lower()

                        for champ, mots_cles in champs_cibles.items():
                            if plante[champ]:  # déjà trouvé, on passe
                                continue
                            for mot in mots_cles:
                                if mot in texte and len(texte) < 200:
                                    # On prend le texte de l'élément suivant si disponible
                                    valeur = None
                                    suivant = el.find_next_sibling()
                                    if suivant:
                                        valeur = suivant.get_text(separator=" ",strip=True)
                                    if not valeur:
                                        # Sinon on prend tout le texte de l'élément
                                        valeur = el.get_text(strip=True)
                                    plante[champ] = valeur[:300]  # limite à 300 chars
                                    break
                            else:
                                continue
                            # Un libellé n'attribue qu'un seul champ : évite que
                            # « taille » ne capture aussi « descriptif taille »
                            break
    except AttributeError as e:
        print(f"  [ATTENTION] Impossible d'extraire les caractéristiques : {e}")
        print("  Caractéristiques techniques extraites")


    # ── Description ───────────────────────────────────────────────────
    # Chercher le bloc de description principal
    desc = None
    for balise in ["description", "product-description", "desc", "detail"]:
        bloc = soup.find(class_=re.compile(balise, re.I))
        if bloc:
            desc = bloc.get_text(separator=" ", strip=True)
            break

    if not desc:
        # Chercher les paragraphes longs (probablement la description)
        paragraphes = [p.get_text(strip=True) for p in soup.find_all("p") if len(p.get_text(strip=True)) > 100]
        desc = " ".join(paragraphes[:3]) if paragraphes else None

    plante["description"] = desc[:1000] if desc else None  # limite à 1000 chars

    print(f"  [OK] Scraping terminé : {len([v for v in plante.values() if v])} champs remplis")
    return plante


# ─────────────────────────────────────────────
# NETTOYAGE DES DONNÉES
# ─────────────────────────────────────────────

def nettoyer_donnees(df: pd.DataFrame) -> pd.DataFrame:
    print("\nNettoyage des données...")
    
    # Remplacer les chaînes vides par NaN
    df = df.replace(r'^\s*$', None, regex=True)
    
    # Supprimer les doublons sur l'URL
    df = df.drop_duplicates(subset=['url'], keep='first')
    
    print(f"  [OK] {len(df)} ligne(s) après nettoyage")
    return df

# ─────────────────────────────────────────────
# STOCKAGE DANS SQLITE
# ─────────────────────────────────────────────

def initialiser_base(conn: sqlite3.Connection):
    """
    Crée les tables SQLite si elles n'existent pas encore.
    """
    conn.execute("""
        CREATE TABLE IF NOT EXISTS plantes (
            id                  INTEGER PRIMARY KEY AUTOINCREMENT,
            url                 TEXT UNIQUE,
            nom_complet         TEXT,
            nom_latin           TEXT,
            hauteur             TEXT,
            largeur             TEXT,
            croissance          TEXT,
            couleur_fleur       TEXT,
            periode_floraison   TEXT,
            type_inflorescence  TEXT,
            persistance_feuillage TEXT,
            couleur_feuillage   TEXT,
            periode_plantation TEXT,
            rusticite          TEXT,
            exposition         TEXT,
            ph_sol             TEXT,
            type_sol           TEXT,
            humidite_sol       TEXT,
            taille             TEXT,
            desc_taille        TEXT,
            periode_taille     TEXT,
            description        TEXT,
            parfum             TEXT,
            image_url          TEXT,
            date_scraping      TEXT DEFAULT CURRENT_TIMESTAMP
        )
    """)
    columns = {
        row[1] for row in conn.execute("PRAGMA table_info(plantes)").fetchall()
    }
    if "image_url" not in columns:
        conn.execute("ALTER TABLE plantes ADD COLUMN image_url TEXT")
    if "parfum" not in columns:
        conn.execute("ALTER TABLE plantes ADD COLUMN parfum TEXT")
    conn.commit()
    print("  [OK] Base SQLite initialisée")


def sauvegarder_en_base(df: pd.DataFrame, db_path: str):
    """
    Insère ou met à jour les plantes dans la base SQLite.
    """
    print(f"\nSauvegarde dans '{db_path}'...")

    conn = sqlite3.connect(db_path)
    initialiser_base(conn)

    for _, row in df.iterrows():
        data = row.to_dict()

        # Colonnes attendues dans la table
        colonnes = [
            "url", "nom_complet", "nom_latin",
            "hauteur", "largeur", "croissance", "couleur_fleur",
            "periode_floraison", "type_inflorescence", 
            "persistance_feuillage", "couleur_feuillage",
            "periode_plantation", "rusticite", "exposition",
            "ph_sol", "type_sol", "humidite_sol",
            "taille", "desc_taille", "periode_taille",
            "description", "parfum", "image_url"
        ]

        valeurs = {col: data.get(col) for col in colonnes}

        placeholders = ", ".join([f":{col}" for col in colonnes])
        cols_str = ", ".join(colonnes)
        update_str = ", ".join([f"{col} = :{col}" for col in colonnes if col != "url"])

        conn.execute(f"""
            INSERT INTO plantes ({cols_str})
            VALUES ({placeholders})
            ON CONFLICT(url) DO UPDATE SET {update_str}
        """, valeurs)

    conn.commit()

    # Vérification
    total = conn.execute("SELECT COUNT(*) FROM plantes").fetchone()[0]
    print(f"  [OK] {total} plante(s) au total dans la base")

    conn.close()


# ─────────────────────────────────────────────
# PROGRAMME PRINCIPAL
# ─────────────────────────────────────────────

def scraper_recherche(
    search_text: str,
    limit: int | None = None,
    progress_callback: Callable[[str, int, int], None] | None = None,
) -> list[dict]:
    search_text = search_text.strip()
    if not search_text:
        raise ValueError("Le texte de recherche ne peut pas être vide.")

    if progress_callback:
        progress_callback("catalogue", 0, 0)
    urls = get_urls_from_search(search_text)
    if limit is not None:
        urls = urls[:limit]

    resultats = []
    if progress_callback:
        progress_callback("scraping", 0, len(urls))
    for i, url in enumerate(urls):
        if progress_callback:
            progress_callback("plant", i, len(urls))
        donnees = scraper_fiche(url)
        if donnees:
            resultats.append(donnees)
        if progress_callback:
            progress_callback("scraping", i + 1, len(urls))

        if i < len(urls) - 1:
            print(f"  [PAUSE] {DELAI_ENTRE_REQUETES}s...")
            time.sleep(DELAI_ENTRE_REQUETES)

    return resultats


def main():
    print("=" * 55)
    print("  Scraper Plantes ")
    print("=" * 55)

    resultats = scraper_recherche(SEARCH_TEXT)

    if not resultats:
        print("\nAucune donnée récupérée.")
        return

    # Créer le DataFrame pandas
    df = pd.DataFrame(resultats)
    print(f"\nDataFrame créé : {df.shape[0]} ligne(s), {df.shape[1]} colonne(s)")

    # Nettoyer
    df = nettoyer_donnees(df)

    # Sauvegarder en SQLite
    sauvegarder_en_base(df, DB_PATH)

    print(f"\nTerminé ! Base de données : '{os.path.abspath(DB_PATH)}'")

if __name__ == "__main__":
    main()
