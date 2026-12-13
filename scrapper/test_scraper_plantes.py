import sqlite3
import unittest
from unittest.mock import Mock, patch

from scraper_plantes import initialiser_base, rechercher_candidats, scraper_fiche


class SearchCandidateTests(unittest.TestCase):
    def test_returns_catalogue_names_without_loading_plant_details(self):
        response = Mock()
        response.json.return_value = [
            {
                "type": "product",
                "title": "Magnolia stellata Rosea - Magnolia étoilé",
                "url": "https://www.promessedefleurs.com/magnolia.html",
            },
            {
                "type": "category",
                "title": "Magnolias",
                "url": "https://www.promessedefleurs.com/magnolias.html",
            },
            {
                "type": "product",
                "title": "Magnolia externe",
                "url": "https://example.test/magnolia.html",
            },
        ]

        with patch("scraper_plantes.requests.get", return_value=response) as get:
            candidates = rechercher_candidats("magnolia", limit=5)

        get.assert_called_once()
        self.assertEqual(
            candidates,
            [
                {
                    "name": "Magnolia stellata Rosea - Magnolia étoilé",
                    "url": "https://www.promessedefleurs.com/magnolia.html",
                }
            ],
        )


class PlantImageTests(unittest.TestCase):
    def test_adds_image_column_to_existing_catalogue_database(self):
        connection = sqlite3.connect(":memory:")
        connection.execute("CREATE TABLE plantes (id INTEGER PRIMARY KEY)")

        initialiser_base(connection)

        columns = {
            row[1] for row in connection.execute("PRAGMA table_info(plantes)")
        }
        self.assertIn("image_url", columns)
        connection.close()

    def test_prefers_a_small_srcset_variant(self):
        response = Mock()
        response.text = """
            <html>
              <body>
                <img itemprop="image"
                     src="/images/magnolia-large.jpg"
                     srcset="/images/magnolia-small.jpg 320w,
                             /images/magnolia-medium.jpg 720w,
                             /images/magnolia-large.jpg 1440w">
              </body>
            </html>
        """

        with patch("scraper_plantes.requests.get", return_value=response):
            plant = scraper_fiche(
                "https://www.promessedefleurs.com/magnolia.html",
            )

        self.assertEqual(
            plant["image_url"],
            "https://www.promessedefleurs.com/images/magnolia-medium.jpg",
        )

    def test_extracts_secure_open_graph_image_url(self):
        response = Mock()
        response.text = """
            <html>
              <head>
                <meta property="og:image" content="/images/magnolia-thumb.jpg">
              </head>
              <body><h1>Magnolia étoilé</h1></body>
            </html>
        """

        with patch("scraper_plantes.requests.get", return_value=response):
            plant = scraper_fiche(
                "https://www.promessedefleurs.com/magnolia.html",
            )

        self.assertEqual(
            plant["image_url"],
            "https://www.promessedefleurs.com/images/magnolia-thumb.jpg",
        )

    def test_ignores_non_https_image_urls(self):
        response = Mock()
        response.text = """
            <html>
              <head>
                <meta property="og:image" content="http://images.test/plant.jpg">
              </head>
              <body><h1>Magnolia étoilé</h1></body>
            </html>
        """

        with patch("scraper_plantes.requests.get", return_value=response):
            plant = scraper_fiche(
                "https://www.promessedefleurs.com/magnolia.html",
            )

        self.assertIsNone(plant["image_url"])


class PlantScentTests(unittest.TestCase):
    def test_extracts_flower_scent_from_plant_page(self):
        response = Mock()
        response.text = """
            <html>
              <body>
                <main>
                  <div id="description">
                    <div class="u-alternate-rows">
                      <span>Parfum de la fleur</span><span>Parfumé</span>
                    </div>
                  </div>
                </main>
              </body>
            </html>
        """

        with patch("scraper_plantes.requests.get", return_value=response):
            plant = scraper_fiche(
                "https://www.promessedefleurs.com/magnolia.html",
            )

        self.assertEqual(plant["parfum"], "Parfumé")

    def test_extracts_scent_from_short_parfum_label(self):
        response = Mock()
        response.text = """
            <html>
              <body>
                <main>
                  <div id="description">
                    <div class="u-alternate-rows">
                      <span>Parfum</span><span>Parfumée, jasmin</span>
                    </div>
                  </div>
                </main>
              </body>
            </html>
        """

        with patch("scraper_plantes.requests.get", return_value=response):
            plant = scraper_fiche(
                "https://www.promessedefleurs.com/sarcococca.html",
            )

        self.assertEqual(plant["parfum"], "Parfumée, jasmin")

    def test_keeps_scent_none_when_page_has_no_scent_section(self):
        response = Mock()
        response.text = """
            <html>
              <body><h1>Magnolia étoilé</h1></body>
            </html>
        """

        with patch("scraper_plantes.requests.get", return_value=response):
            plant = scraper_fiche(
                "https://www.promessedefleurs.com/magnolia.html",
            )

        self.assertIsNone(plant["parfum"])

    def test_adds_scent_column_to_existing_catalogue_database(self):
        connection = sqlite3.connect(":memory:")
        connection.execute("CREATE TABLE plantes (id INTEGER PRIMARY KEY)")

        initialiser_base(connection)

        columns = {
            row[1] for row in connection.execute("PRAGMA table_info(plantes)")
        }
        self.assertIn("parfum", columns)
        connection.close()


if __name__ == "__main__":
    unittest.main()
